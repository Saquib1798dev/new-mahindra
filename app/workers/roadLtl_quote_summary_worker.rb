class RoadLtlQuoteSummaryWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(quote_id, recipients, cc_emails, link, user_id)
    quote = Quote.find_by(id: quote_id)
    user = User.find_by(id: user_id)
    return unless quote && user

    QuoteMailer.road_ltl_quote_summary_to_service_provider(quote, recipients, cc_emails, link, user).deliver_now
  end
end
