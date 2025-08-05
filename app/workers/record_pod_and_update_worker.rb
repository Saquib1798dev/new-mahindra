class RecordPodAndUpdateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(transport_order_id, requestable_id, requestable_class, delivery_attrs)
    transport_order = TransportOrder.find_by(id: transport_order_id)
    return unless transport_order

    requestable = requestable_class.constantize.find_by(id: requestable_id)
    return unless requestable

    transport_order.record_pod_and_update(delivery_attrs)
  end
end
