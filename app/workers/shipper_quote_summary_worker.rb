class ShipperQuoteSummaryWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(quote_id, email_ids, user_id)
    quote = Quote.find_by(id: quote_id)
    user = User.find_by(id: user_id)
    return unless quote && user

    QuoteMailer.summary_to_shipper(quote, email_ids, user).deliver_now
  end
end
