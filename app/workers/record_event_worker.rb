# app/workers/record_event_worker.rb
class RecordEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_class, record_id, re_record)
    Rails.logger.info("RecordEventWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.record_event(re_record)
      Rails.logger.info("RecordEventWorker finished for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("RecordEventWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
