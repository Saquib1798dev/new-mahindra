class RecordPodEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, class_name, facility_id, facility_class_name, user_id, description, event_type)
    record   = class_name.constantize.find(record_id)
    facility = (facility_class_name.presence || "Facility").constantize.find(facility_id)

    return unless record.respond_to?(:record_pod_event!)
    record.record_pod_event!(facility, user_id, Time.current, description, event_type)

  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "#{self.class.name}: not found -> #{e.class}: #{e.message} (record_id=#{record_id}, facility_id=#{facility_id})"
    raise  # let Sidekiq retry if you want
  end
end
