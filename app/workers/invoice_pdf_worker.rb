class InvoicePdfWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'generate-invoice'
    
  def perform(i_id, i_class)
    #invoice = i_class.constantize.find(i_id)
    MnmObExtension.new.send_invoice_pdf(i_id)
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "InvoicePdfWorker: Not found ID=#{i_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end 
end