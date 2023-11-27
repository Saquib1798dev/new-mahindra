#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "archiving auto track ct tasks.."
puts "started task archival at #{Time.current}"
LEAD_DAYS_FOR_REMOVE=60
MAX_REMOVE_RECORDS=4000

task_ids = Ct::Task.where(status: 'closed').where('closed_at < ?', LEAD_DAYS_FOR_REMOVE.days.ago).order(:id).select(:id).limit(MAX_REMOVE_RECORDS).map(&:id)
Ct::Task.transaction do 
  task_ids.each {|tid| ActsAsXapian::ActsAsXapianJob.create!(action: 'destroy', model: 'Ct::Task', model_id: tid)}
  Ct::TaskAudit.where(task_id: task_ids).delete_all
  Ct::SubTask.where(task_id: task_ids).delete_all
  Ct::Task.where(id: task_ids).delete_all
end

puts "finished archiving #{task_ids.size} tasks: earliest closed_at #{Ct::Task.where(status: 'closed').where('closed_at < ?', LEAD_DAYS_FOR_REMOVE.days.ago).order(:id).first.try(:closed_at)}"
puts "ended task archival at #{Time.current}"
puts "**************************"
