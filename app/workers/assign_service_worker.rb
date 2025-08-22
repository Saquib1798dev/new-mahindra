class AssignServiceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(to_id)
    transport_order = TransportOrder.find(to_id) # raises ActiveRecord::RecordNotFound if missing
    Rails.logger.info "AssignServiceWorker: Found transport_order ID=#{transport_order.id}"
    transport_order.assign_service_lane
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "AssignServiceWorker: Not found ID=#{to_id} (#{e.class}: #{e.message})"
    raise e
  rescue ActiveRecord::Deadlocked => e
    Rails.logger.warn  "AssignServiceWorker: Deadlock for ID=#{to_id}. Retrying… (#{e.class}: #{e.message})"
    raise e
  rescue StandardError => e
    Rails.logger.error "AssignServiceWorker: Error for ID=#{to_id} -> #{e.class}: #{e.message}"
    raise e
  end
end
