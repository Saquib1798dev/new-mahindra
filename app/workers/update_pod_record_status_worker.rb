class UpdatePodRecordStatusWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(consignment_class, consignment_id, current_user_id, event_master_record_id, event_location = nil, event_occured_at_time = nil)
    consignment = consignment_class.constantize.find(consignment_id)
    consignment.update_pod_record_status(
      current_user_id,
      event_master_record_id,
      event_location,
      event_occured_at_time
    )
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "UpdatePodRecordStatusWorker: Not found ID=#{consignment_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sideki     
  end
end
