class RecordClosureDataOnStopWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_owner_id, record_owner_class, planned_stop_id, closure_time, close_delay_reason_id)
    record_owner = record_owner_class.constantize.find_by(id: record_owner_id)
    planned_stop = PlannedStop.find_by(id: planned_stop_id)

    return unless record_owner && planned_stop

    record_owner.record_closure_data_on_stop(planned_stop, closure_time, close_delay_reason_id)
  end
end
