class EventSmsWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(phone_number, content, sender_id, customer_id)
    EventSmsNotifier.new.send_sms(phone_number, content, sender_id, customer_id)
  end
end