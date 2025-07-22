# app/workers/quote_summary_to_ops_worker.rb
class QuoteSummaryToOpsWorker
  include Sidekiq::Worker
  sidekiq_options queue: :mailers        # or :default if you don’t use a mailers queue

  # Pass only JSON-safe args: quote_id (integer) and recipients (array of strings)
  def perform(quote_id, recipients)
    quote = Quote.find_by(id: quote_id)

    unless quote
      Rails.logger.warn "QuoteSummaryToOpsWorker: quote #{quote_id} not found"
      return
    end

    # Make sure recipients is an array (in case the caller passed a scalar)
    recipients = Array(recipients)

    QuoteMailer.summary_to_ops(quote, recipients).deliver_now
  end
end
