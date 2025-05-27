# app/workers/initiate_xapian_reindex_worker.rb
class InitiateXapianReindexWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # Or use :search, :xapian etc. if isolating

  def perform(record_class, record_id)
    Rails.logger.info("▶ InitiateXapianReindexWorker started for #{record_class}(#{record_id})")

    record = record_class.constantize.find_by(id: record_id)
    if record
      record.initiate_xapian_reindex_for_relationship_offline
      Rails.logger.info("✅ Xapian reindex completed for #{record_class}(#{record_id})")
    else
      Rails.logger.warn("⚠ InitiateXapianReindexWorker: #{record_class}(#{record_id}) not found")
    end
  end
end
