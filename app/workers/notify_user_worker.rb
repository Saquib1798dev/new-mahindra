class NotifyUserWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(class_name, dispatch_json, response_body)
    GatiTrackingIntegration.notify_user(dispatch_json, response_body)
  end

end
