class UpdateExtnWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'default'
  
    def perform(to_id,refresh)
        transport_order = TransportOrder.find_by(id: lane_id)
        if transport_order
        transport_order.update_extn_attr(refresh)
        else
        Rails.logger.error "UpdateExtnWorker: Failed to find transport_order with ID: #{transport_order_id}"
        end
    rescue StandardError => e
        Rails.logger.error "UpdateExtnWorker: Error - #{e.message}"
    end
end