
Delayed::Worker.destroy_failed_jobs = false
if Rails.env == 'testing'
    Delayed::Worker.logger = Logger.new(File.join(Rails.root, 'log', Rails.env + '_delayed_job.log'))
    #Delayed::Worker.logger = Logger.new(File.join('/shared/shipx/app/shared/', 'log','testing_delayed_job.log'))
else
    Delayed::Worker.logger = Logger.new(File.join(Rails.root, 'log', Rails.env + '_delayed_job.log'))
end 
Delayed::Worker.default_queue_name = 'upgrade'

Delayed::Worker.max_attempts = 10
Delayed::Worker.sleep_delay = 5
Delayed::Worker.max_run_time = 2.minutes