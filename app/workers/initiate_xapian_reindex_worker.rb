class InitiateXapianReindexWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  def perform(record_class, record_id)
    begin
      Rails.logger.info("InitiateXapianReindexWorker started for #{record_class}(#{record_id})")
      ActiveRecord::Base.connection_pool.with_connection do
        record = record_class.constantize.find(record_id)
        if record.present?
          # def record.connection
          #   self.class.connection
          # end
          record.send(:initiate_xapian_reindex_for_relationship_offline)
          Rails.logger.info("Xapian reindex completed for #{record_class}(#{record_id})")
        else
          Rails.logger.warn("InitiateXapianReindexWorker: #{record_class}(#{record_id}) not found")
        end
      end
    rescue => e
      Rails.logger.error "InitiateXapianReindexWorker: #{record_class}(#{record_id}) #{e.class}: #{e.message}"
      raise
    end
  end
end
