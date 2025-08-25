# app/workers/send_success_webhook_worker.rb
class SendSuccessWebhookWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(trip_id)
    Rails.logger.info "SendSuccessWebhookWorker 0 >>>>>>>>>>>> #{trip_id}"
    trip = Manifest.find_by(id: trip_id)
    Rails.logger.info "SendSuccessWebhookWorker 1 >>>>>>>>>> #{trip.inspect}"
    return unless trip.present?

    DealerportalWebhookIntegration.send_success(trip)
  end
end