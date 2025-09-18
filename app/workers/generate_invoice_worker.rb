class GenerateInvoiceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'generate-invoice', retry: 5

  def perform(transport_order_id, service_date)
    begin
      transport_order = TransportOrder.find(transport_order_id)
    rescue ActiveRecord::RecordNotFound => e
      Rails.logger.error("TransportOrder not found with this id : #{transport_order_id}")
      raise
    end
    transport_order.generate_invoice(service_date&.to_date)
  end
end
