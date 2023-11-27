#!/usr/bin/env ruby
require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "Deleting DelayedJobs..."
#Delayed::Job.delete_all

puts "Deleting EntityPermission..."
EntityPermission.delete_all

puts "Contracts..."
Contract.order('id DESC').each do |r|
   r.send_later :migrate_permissions
end

puts "Lanes..."
Lane.order('id DESC').each do |r|
  r.send_later :migrate_permissions
end

puts "Requests...."
Request.order('id DESC').each do |r|
  r.send_later :migrate_permissions
end

puts "Responses...."
Response.order('id DESC').each do |r|
  r.send_later :migrate_permissions
end


puts "Done.."
puts "Keep checking background worker.."
