# config/initializers/active_record_extensions.rb

# Explicitly load the model before using it
# require_dependency 'sidekiq_worker'

# Rails.application.config.to_prepare do
#   ActiveRecord::Base.class_eval do
#       def is_worker_active?(worker_name)
#       worker = SidekiqWorker.where(worker_name: worker_name&.to_s).last
#       worker.present? && worker.is_active
#       end
#   end
# end
  