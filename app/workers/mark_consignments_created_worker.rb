class MarkConsignmentsCreatedWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(quote_id)
    quote = Quote.find_by(id: quote_id)
    return unless quote

    quote.mark_as_consignments_created!
  end
end
