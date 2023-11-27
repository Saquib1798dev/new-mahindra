Delayed::Worker.destroy_failed_jobs = false
Delayed::Worker.logger = Logger.new(File.join(Rails.root, 'log', Rails.env + '_delayed_job.log'))
Delayed::Worker.default_queue_name = 'default'
