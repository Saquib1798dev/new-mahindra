class SetTotalChargeWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(invoice_id)
    invoice = Invoice.find_by(id: invoice_id)
    return unless invoice

    invoice.set_total_charge
  end
end
