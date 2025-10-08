# app/workers/bulk_invoice_email_worker.rb
class BulkInvoiceEmailWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  # def perform(bulk_invoice_params, company_id, user_id)
  #   company = Company.find(company_id)
  #   user = User.find(user_id)
  #   if bulk_invoice_params.is_a?(String)
  #     bulk_invoice_params = bulk_invoice_params.gsub('=>', ':')
  #     bulk_invoice_params = JSON.parse(bulk_invoice_params)
  #   end
  #   bulk_invoice_params = bulk_invoice_params.deep_symbolize_keys

  #   Invoice.email_bulk_invoices(bulk_invoice_params, company.id, user)
  # end

  # new code added due to the bulk invoice email break after 15 invoice # ticket -> #I1915
  def perform(bulk_invoice_params, company_id, user_id)
    company = Company.find(company_id)
    user = User.find(user_id)
    bulk_invoice_params = bulk_invoice_params.deep_symbolize_keys if bulk_invoice_params.is_a?(Hash)
    Invoice.email_bulk_invoices(bulk_invoice_params, company.id, user)
  end
end
