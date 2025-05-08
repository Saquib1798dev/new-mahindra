class SendSmsWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(user_id, message, mobile_number, content_id)
    user = User.find_by(id: user_id)
    return unless user
    user.send_sms(message, mobile_number, false, nil, nil, content_id)
  end
end
