class RefreshDetentionDaysWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'refresh_detention_days'

  def perform(record_id)
    record = TransportOrder.find_by(id: record_id)
    return unless record

    record.refresh_detention_days
  end
end
