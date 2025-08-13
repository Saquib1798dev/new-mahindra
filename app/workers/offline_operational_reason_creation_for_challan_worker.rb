class OfflineOperationalReasonCreationForChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eventable_id, eventable_class, challan_id, challan_or_id, challan_or_class)
    eventable = eventable_class.safe_constantize&.find_by(id: eventable_id)
    challan = Challan.find_by(id: challan_id)
    challan_or = challan_or_class&.safe_constantize&.find_by(id: challan_or_id)

    return unless eventable && challan

    eventable.offline_operational_reason_creation_for_challan(challan, challan_or)
  end
end
