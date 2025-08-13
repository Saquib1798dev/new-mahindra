# app/workers/prepare_pods_zip_worker.rb
class PreparePodsZipWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(invoice_id)
    invoice = Invoice.find_by(id: invoice_id)

    unless invoice
      Rails.logger.warn "PreparePodsZipWorker: invoice #{invoice_id} not found"
      return
    end

    # run the original method
    invoice.prepare_pods_zip
  end
end
