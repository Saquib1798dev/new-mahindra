# app/workers/send_success_webhook_worker.rb
class SendSuccessWebhookWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(trip_id)
    trip = Trip.find_by(id: trip_id)
    return unless trip.present?

    DealerportalWebhookIntegration.send_success(trip)
  end
end