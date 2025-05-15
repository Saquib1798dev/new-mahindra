class AssignServiceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
   def perform(to_id)
    transport_order = Lr.find_by(id: to_id)
    transport_order = TransportOrder.find_by(id: to_id) if transport_order.nil?
    if transport_order
      transport_order.assign_service_lane
    else
      Rails.logger.error "AssignServiceWorker: Failed to find transport_order with ID: #{transport_order_id}"
    end
  rescue StandardError => e
    Rails.logger.error "AssignServiceWorker: Error - #{e.message}"
  end
end