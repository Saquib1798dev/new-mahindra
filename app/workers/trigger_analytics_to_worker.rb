class TriggerAnalyticsToWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
 
  def perform(to_id)
    Rails.logger.info "inside TriggerAnalyticsToWorker #{to_id}"
    transport_order = TransportOrder.find_by(id: to_id)
    if transport_order
      Rails.logger.info "TriggerAnalyticsToWorker: Found transport_order with ID: #{transport_order&.id}"
      transport_order.trigger_analytics_jobs_for_related_models_for_to
    else
      Rails.logger.error "TriggerAnalyticsToWorker: Failed to find transport_order with ID: #{to_id}"
    end
  rescue StandardError => e
    Rails.logger.error "TriggerAnalyticsToWorker: Error occurred - #{e.message}"
  end
end