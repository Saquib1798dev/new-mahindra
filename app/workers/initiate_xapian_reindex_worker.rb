class InitiateXapianReindexWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'  # You can change queue if needed

  def perform(record_class, record_id)
    Rails.logger.info("InitiateXapianReindexWorker started for #{record_class}(#{record_id})")

    ActiveRecord::Base.connection_pool.with_connection do
      record = record_class.constantize.find_by(id: record_id)

      if record
        record.send(:initiate_xapian_reindex_for_relationship_offline)
        Rails.logger.info("Xapian reindex completed for #{record_class}(#{record_id})")
      else
        Rails.logger.warn("InitiateXapianReindexWorker: #{record_class}(#{record_id}) not found")
      end
    end
  end
end
