# app/workers/cancel_quote_worker.rb
class CancelQuoteWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(quote_id, quote_params)
    quote = Quote.find_by(id: quote_id)
    return unless quote

    quote.cancel(quote_params)
  end
end
