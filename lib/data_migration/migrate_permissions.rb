#!/usr/bin/env ruby
require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "Deleting DelayedJobs..."
#Delayed::Job.delete_all

puts "Deleting EntityPermission..."
EntityPermission.delete_all

puts "Contracts..."
Contract.order('id DESC').each do |r|
  if SidekiqWorker.is_worker_active?(MigratePermissionsWorker)
    Rails.logger.info("Sidekiq active - queuing MigratePermissionsWorker")
    MigratePermissionsWorker.perform_async(r.id)
  else
    Rails.logger.info("Sidekiq inactive - using Delayed Job for migrate_permissions")
    r.send_later(:migrate_permissions)
  end
end

puts "Lanes..."
Lane.order('id DESC').each do |r|
  if SidekiqWorker.is_worker_active?(MigratePermissionsWorker)
    Rails.logger.info("Sidekiq active - queuing MigratePermissionsWorker")
    MigratePermissionsWorker.perform_async(r.id)
  else
    Rails.logger.info("Sidekiq inactive - using Delayed Job for migrate_permissions")
    r.send_later(:migrate_permissions)
  end
end

puts "Requests...."
Request.order('id DESC').each do |r|
  if SidekiqWorker.is_worker_active?(MigratePermissionsWorker)
    Rails.logger.info("Sidekiq active - queuing MigratePermissionsWorker")
    MigratePermissionsWorker.perform_async(r.id)
  else
    Rails.logger.info("Sidekiq inactive - using Delayed Job for migrate_permissions")
    r.send_later(:migrate_permissions)
  end
end

puts "Responses...."
Response.order('id DESC').each do |r|
  if SidekiqWorker.is_worker_active?(MigratePermissionsWorker)
    Rails.logger.info("Sidekiq active - queuing MigratePermissionsWorker")
    MigratePermissionsWorker.perform_async(r.id)
  else
    Rails.logger.info("Sidekiq inactive - using Delayed Job for migrate_permissions")
    r.send_later(:migrate_permissions)
  end
end


puts "Done.."
puts "Keep checking background worker.."
