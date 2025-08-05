class RecordReceivedByConsigneeEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, class_name, facility_id, facility_class_name, user_id, event_time, description)
    record = class_name.constantize.find_by(id: record_id)
    facility = facility_class_name.constantize.find_by(id: facility_id)
    return unless record && facility && record.respond_to?(:record_received_by_consignee_event!)

    record.record_received_by_consignee_event!(facility, user_id, event_time, description)
  end
end
