class UpdateInvoice < BaseImport
	FIELDS = { 'invoice_number'             => {:title=> 'Invoice Number',:mandatory=>true,:primary=>true},
             'current_user_id'            => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'shipper_id'                 => {modifier: proc{|i,x,v| i.shipper_id}},
             'customer_ref_number'                       => {:title => 'Customer Ref Number', :mandatory=> true}
           }

  CONFIG = { model:                  Invoice, 
             type:                   :transaction, 
             dbaction:               :update,
             custom_update_action:   :update_customer_ref_number_invoice
             }

  def update_customer_ref_number_invoice(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    service_provider = current_company
    user = current_user
    shipper_id = attrs['shipper_id']
    customer_ref_number = attrs[:customer_ref_number]
    invoice_number = attrs[:invoice_number]
    invoice = Invoice.find_by(number: invoice_number)
    raise APIError.new(message: "Invoice Number Invalid", status: APIError::RecordInvalid) unless invoice.present?
    # Update the customer_ref_number for the found invoice
	  if invoice.update(customer_ref_number: customer_ref_number)
	  	invoice.events.create!(:creator_id => user&.id,
                            :reported_by => user.try(:name),
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(invoice.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => "Invoice #{invoice.number} updated successfully with Customer Ref Number #{customer_ref_number}."
                            )
	    Rails.logger.info "Invoice #{invoice.number} updated successfully with Customer Ref Number #{customer_ref_number}"
	  else
	    raise APIError.new(message: invoice.errors.full_messages.join(', '), status: APIError::RecordInvalid)
	  end
  end

  def current_user
    return nil unless file_upload_user_id.present?
    @current_user ||= User.find_by_id(file_upload_user_id)
  end

  def current_company
    @current_company ||= current_user.try(:company)
  end
end