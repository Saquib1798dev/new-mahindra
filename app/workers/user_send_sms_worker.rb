class UserSendSmsWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id, message, mobile_number, mail_on_fail = false, sender_id = nil, company_id = nil, content_id = nil)
    user = User.find_by(id: user_id)
    return unless user

    user.send_sms(message, mobile_number, mail_on_fail, sender_id, company_id, content_id)
  end
end
