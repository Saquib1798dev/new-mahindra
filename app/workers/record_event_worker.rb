# app/workers/record_event_worker.rb
class RecordEventWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(record_class, record_id, re_record)
  begin 
    Rails.logger.info("RecordEventWorker started for #{record_class}(#{record_id})")
    record = record_class.constantize.find(record_id)
    record.record_event(re_record)
    Rails.logger.info("RecordEventWorker finished for #{record_class}(#{record_id})")
  rescue ActiveRecord::RecordNotFound
    Rails.logger.warn("RecordEventWorker: #{record_class}(#{record_id}) not found")
  end
end
