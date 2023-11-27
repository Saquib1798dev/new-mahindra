#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "auto closing of tasks started.."
puts "started at #{Time.current}"

company_id = (ARGV[0]).to_i
puts "company_id #{company_id}"

return unless company_id.present?

company = Company.find_by_id(company_id)

puts "company name #{company&.name}"
task_type_ids   = company.approval_and_execution_task_type_ids
closeable_tasks = Ct::Task.where(status: Ct::Task::OPEN_TASK_STATUSES).where("task_type_id in (?) AND auto_close_after <= ?", task_type_ids, Time.current)

puts "task ids are #{closeable_tasks.map(&:id)}"

closeable_tasks.each do |task|
  next unless task.auto_closure_allowed?
  next if task.trackable_type == "MarketVehicleAuth"
  params           = {}
  params[:ct_task] = {} 
  if task.auto_approve_or_complete_allowed?
    params[:state] = task.task_type_category_name == "Execution" ? "completed" : "approved"
    params[:ct_task][:closing_reason_code_id] = task.auto_close_reason_code_id
    params[:ct_task][:notes]                  = "Auto #{params[:state]}."
  elsif task.auto_reject_allowed?
    params[:state] = "rejected"
    params[:ct_task][:closing_reason_code_id] = task.auto_close_reason_code_id
    params[:ct_task][:notes]                  = "Auto #{params[:state]}."
  end
  task.update_task(params)
end
puts "finished auto closing of tasks"
puts "ended at #{Time.current}"
puts "**************************"
