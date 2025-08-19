class UpdateExtnWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'default'
  
    def perform(to_id,refresh)
        transport_order = TransportOrder.find_by(id: to_id)
        if transport_order
            Rails.logger.info "UpdateExtnWorker: Found transport_order with ID: #{transport_order&.id}"
            transport_order.update_extn_attr(refresh)
        else
        Rails.logger.error "UpdateExtnWorker: Failed to find transport_order with ID: #{to_id}"
        end
    rescue StandardError => e
        Rails.logger.error "UpdateExtnWorker: Error - #{e.message}"
    end
end