class RefreshDetentionDaysWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'refresh_detention_days'

  def perform(record_id)
    record = TransportOrder.unscoped.find(record_id)
    record.refresh_detention_days
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "RefreshDetentionDaysWorker: Not found ID=#{record_id} (#{e.class}: #{e.message})"
    raise
  end
end
