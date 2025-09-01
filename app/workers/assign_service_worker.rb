class AssignServiceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default' # default retries apply

  def perform(to_id)
    transport_order = TransportOrder.find(to_id) # raises if missing
    Rails.logger.info "AssignServiceWorker: Found transport_order ID=#{transport_order.id}"
    transport_order.assign_service_lane

  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "AssignServiceWorker: Not found ID=#{to_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end 
end
