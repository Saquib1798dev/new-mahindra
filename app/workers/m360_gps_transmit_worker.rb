class M360GpsTransmitWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id)
    challan = Challan.find_by(id: challan_id)
    return unless challan

    M360unifiedGpsIntegration::Dispatch.new(challan).transmit
  end
end
