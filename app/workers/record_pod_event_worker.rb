class RecordPodEventWorker
  include Sidekiq::Worker

  def perform(record_id, class_name, facility_id, facility_class_name, user_id, event_time, description, event_type)
    record = class_name.constantize.find_by(id: record_id)
    facility = facility_class_name.constantize.find_by(id: facility_id)
    return unless record && facility && record.respond_to?(:record_pod_event!)
    event_time = Time.now
    record.record_pod_event!(facility, user_id, event_time, description, event_type)
  end
end
