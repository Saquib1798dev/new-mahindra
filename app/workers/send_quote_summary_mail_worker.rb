# app/workers/send_quote_summary_mail_worker.rb
class SendQuoteSummaryMailWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(quote_id, emails)
    quote = Quote.find(quote_id)
    quote.send_quote_summary_mail(quote, emails)
  end
end
