# == Schema Information
#
# Table name: revision_request_headers
#
#  id               :integer          not null, primary key
#  entityable_id    :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  entityable_type  :string(25)
#  revision_type_id :integer
#  active           :boolean          default(TRUE)
#  approver_notes   :string(255)
#  requester_notes  :string(255)
#

class Uiapi::BulkInvoiceManageController < Uiapi::UiapisController

	def submit_invoices
    	invoices = Invoice.where(id: params[:bulk_invoice_manage][:invoice_list_ids])
    	_invoice_date = params[:bulk_invoice_manage][:invoice_date].presence
    	respond_to do |format|
    		if _invoice_date.present? && !(_invoice_date.try(:to_time).try(:localtime) <= Date.current)
    			format.json{render json: {exception:{ message: "Cannot Submit Invoices. Invoice Date cannot be greater than current date"} }, status: :unprocessable_entity}
    		else
    			invoices.each{ |invoice| invoice.submit!(current_company, params[:bulk_invoice_manage]) } 
					format.json{render json: {message: "#{invoices.size} Invoices Submitted successfully"}, status: :ok}
				end
			end
  	end

  	def email_invoices
		Rails.logger.info("Aishwarya250: #{params[:bulk_invoice_manage]}, #{current_company_id}, #{current_user}, #{params[:bulk_invoice_manage][:invoice_list_ids]} ")	
			if SidekiqWorker.is_worker_active?(BulkInvoiceEmailWorker) 
				Rails.logger.info("after the statement-BulkInvoiceEmailWorker-xxxx")
				if params[:bulk_invoice_manage][:invoice_list_ids].present?
					BulkInvoiceEmailWorker.perform_async(params[:bulk_invoice_manage].to_unsafe_h, current_company_id, current_user.id)
				end
			else
				Rails.logger.info("delayed job for file email_bulk_invoices delayed job and not sidekiq")
				# Invoice.send_later(:email_bulk_invoices, params[:bulk_invoice_manage], current_company_id, current_user) if params[:bulk_invoice_manage][:invoice_list_ids].present?
				Invoice.send_later_with_options({ queue: 'addnl' }, :email_bulk_invoices, params[:bulk_invoice_manage], current_company_id, current_user) if params[:bulk_invoice_manage][:invoice_list_ids].present?
			end
  		respond_to do |format|
			format.json{render json: {message: "#{params[:bulk_invoice_manage][:invoice_list_ids].size}"}, status: :ok}
		end
  	end

  	def close_invoices
  		invoices = Invoice.where(id: params[:bulk_invoice_manage][:invoice_list_ids])
    	invoices.each{ |invoice|
       invoice.close!(current_user, invoice.customer_id == current_company.id ? "vendor" : "customer") 
      } 
  		respond_to do |format|
			format.json{render json: {message: "#{invoices.size} Invoices Closed successfully"}, status: :ok}
		end
  	end	  

  	def prepare_invoices
  		invoices = Invoice.where(id: params[:bulk_invoice_manage][:invoice_list_ids])
  		_invoice_date = params[:bulk_invoice_manage][:invoice_date].presence
  		invoices.each{ |invoice|
    			invoice.update_invoice_dates!(params[:bulk_invoice_manage]) if _invoice_date.present?
    			invoice.prepare!
    	} 
    	respond_to do |format|		
				format.json{render json: {message: "#{invoices.size}  Invoices prepared successfully"}, status: :ok}
			end
  	end

	def revise_invoices
		ids = params[:bulk_invoice_manage][:invoice_list_ids]
		ids.each do |id|
			invoice = Invoice.find_by(id: id)
			invoice.revise(current_user, true) if invoice.present?
		end
		respond_to do |format|
			format.json{render json: {message: "#{ids.count} Invoices Revised successfully"}, status: :ok}
		end
	end
end
