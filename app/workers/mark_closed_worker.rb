# app/workers/mark_closed_worker.rb
class MarkClosedWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Change to a specific queue if needed

  def perform(record_class, record_id)
    Rails.logger.info("▶ MarkClosedWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.mark_closed
      Rails.logger.info("✅ MarkClosedWorker completed for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("⚠ MarkClosedWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
