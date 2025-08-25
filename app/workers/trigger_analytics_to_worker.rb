class TriggerAnalyticsToWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(to_id)
    Rails.logger.info "inside TriggerAnalyticsToWorker #{to_id}"

    transport_order = TransportOrder.find(to_id) # raises ActiveRecord::RecordNotFound if missing
    Rails.logger.info "TriggerAnalyticsToWorker: Found transport_order with ID: #{transport_order.id}"

    transport_order.trigger_analytics_jobs_for_related_models_for_to
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerAnalyticsToWorker: Not found ID=#{to_id} (#{e.class}: #{e.message})"
    raise e
  rescue ActiveRecord::Deadlocked => e
    Rails.logger.warn  "TriggerAnalyticsToWorker: Deadlock for ID=#{to_id}. Retrying… (#{e.class}: #{e.message})"
    raise e
  rescue StandardError => e
    Rails.logger.error "TriggerAnalyticsToWorker: Error for ID=#{to_id} -> #{e.class}: #{e.message})"
    raise e
  end
end