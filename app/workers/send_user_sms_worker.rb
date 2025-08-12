class SendUserSmsWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(user_id, sms_content, mobile_number, is_flash = false, sender_id = nil, shipx_customer_id = nil, content_id = nil)
    user = User.find_by(id: user_id)
    return unless user

    user.send_sms(sms_content, mobile_number, is_flash, sender_id, shipx_customer_id, content_id)
  end
end
