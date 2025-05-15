class QuoteSummaryToOpsWorker
  include Sidekiq::Worker
  sidekiq_options queue: :mailers

  def perform(quote_id, recipients)
    quote = Quote.find_by(id: quote_id)
    return unless quote

    QuoteMailer.summary_to_ops(quote, recipients).deliver_now
  end
end
