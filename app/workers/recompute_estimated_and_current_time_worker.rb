class RecomputeEstimatedAndCurrentTimeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_id, record_class)
    record = record_class.constantize.find_by(id: record_id)
    return unless record

    record.send(:recompute_estimated_and_current_time_from_manifest_date)
  end
end