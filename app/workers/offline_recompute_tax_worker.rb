class OfflineRecomputeTaxWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(invoice_id)
    invoice = Invoice.find_by(id: invoice_id)
    return unless invoice

    invoice.offline_recompute_tax
  end
end
