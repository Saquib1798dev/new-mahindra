# app/workers/dph_recompute_for_worker.rb
class DphRecomputeForWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # or :recompute if you'd like to isolate it

  def perform(record_class, record_id, revision_dates)
    Rails.logger.info("▶ DphRecomputeForWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.dph_recompute_for(revision_dates)
      Rails.logger.info("✅ DphRecomputeForWorker finished for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("⚠ DphRecomputeForWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
