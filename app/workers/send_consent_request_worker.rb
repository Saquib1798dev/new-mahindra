class SendConsentRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(gps_device_id, gps_device_class, target_id, target_class)
    gps_device = gps_device_class.constantize.find_by(id: gps_device_id)
    target = target_class.constantize.find_by(id: target_id)
    return unless gps_device && target

    gps_device.send_consent_request(target)
  end
end
