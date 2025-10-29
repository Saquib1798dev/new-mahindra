# app/workers/prepare_pods_zip_worker.rb
class PreparePodsZipWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default

  def perform(invoice_id)
    invoice = Invoice.find(invoice_id)
    invoice.prepare_pods_zip
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "PreparePodsZipWorker: Not found ID=#{invoice_id} (#{e.class}: #{e.message})"
    raise
  end
end
