class SendConsentRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(gps_device_id, gps_device_class, target_id, target_class)
    gps_device = gps_device_class.constantize.find(gps_device_id)
    target = target_class.constantize.find(target_id)
    gps_device.send_consent_request(target)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "SendConsentRequestWorker: Not found GPSDevice ID=#{gps_device_id
} or Target ID=#{target_id} (#{e.class}: #{e.message})"
    raise
  end
end
