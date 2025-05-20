class OfflineRecomputeTaxWorker
  include Sidekiq::Worker

  def perform(invoice_id)
    invoice = Invoice.find_by(id: invoice_id)
    return unless invoice

    invoice.offline_recompute_tax
  end
end
