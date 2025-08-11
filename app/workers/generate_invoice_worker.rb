class GenerateInvoiceWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(transport_order_id, service_date)
    transport_order = TransportOrder.find_by(id: transport_order_id)
    return unless transport_order
    transport_order.generate_invoice(service_date&.to_date)
  end
end
