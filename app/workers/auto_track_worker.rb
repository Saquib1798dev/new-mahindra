# app/workers/auto_track_worker.rb
class AutoTrackWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Change if you want a custom queue like :tracking

  def perform(record_class, record_id)
    Rails.logger.info("▶ AutoTrackWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.auto_track
      Rails.logger.info("✅ AutoTrackWorker completed for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("⚠ AutoTrackWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
