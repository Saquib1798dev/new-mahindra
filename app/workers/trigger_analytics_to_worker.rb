
class TriggerAnalyticsToWorker
  include Sidekiq::Worker
  #sidekiq_options queue: 'default'

  def perform(to_id)
    transport_order = TransportOrder.find_by(id: to_id)
    transport_order.trigger_analytics_jobs_for_related_models_for_to
  rescue StandardError => e
    Rails.logger.error "TriggerAnalyticsJobsWorker: Error occurred - #{e.message}"
  end
end