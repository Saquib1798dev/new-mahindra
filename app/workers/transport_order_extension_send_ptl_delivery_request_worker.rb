class TransportOrderExtensionSendPtlDeliveryRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(transport_order_extension_id, challan_id)
    toe = TransportOrderExtension.find_by(id: transport_order_extension_id)
    challan = Challan.find_by(id: challan_id)
    return unless toe && challan

    toe.send_ptl_delivery_request(challan)
  end
end
