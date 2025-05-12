class UpdatePodRecordStatusWorker
  include Sidekiq::Worker

  def perform(transport_order_id, user_id, emr_id)
    transport_order = TransportOrder.find_by(id: transport_order_id)
    emr = EventMasterRecord.find_by(id: emr_id)

    return unless transport_order && emr

    transport_order.update_pod_record_status(user_id, emr)
  end
end
