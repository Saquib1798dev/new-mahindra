class TransportOrderManageProvisionWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'provision'

  def perform(transport_order_id)
    transport_order = TransportOrder.find_by(id: transport_order_id)
    return unless transport_order

    transport_order.manage_provision
  end
end
