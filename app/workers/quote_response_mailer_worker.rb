class QuoteResponseMailerWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(response_id, recipients, link, user_id, base_url)
    response = Response.find(response_id)
    user = User.find(user_id)

    QuoteMailer.response_send_mail(response, recipients, [], link, user, base_url).deliver_now
  end
end
