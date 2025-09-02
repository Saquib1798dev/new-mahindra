class M360GpsTransmitWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'coordinate'

  def perform(challan_id)
    challan = Challan.find(challan_id)
    M360unifiedGpsIntegration::Dispatch.new(challan).transmit
  rescue ActiveRecord::RecordNotFound => e    
    Rails.logger.error "M360GpsTransmitWorker: Not found ID=#{challan_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
