class Integration::Analytics::InvoicesController < Integration::IntegrationsController
  before_action :authenticate_api_user
  before_action :only => [:list] {|c| c.api_authorize_filter(:execute_analytics_apis) }

  def list
    ids= params[:invoice].present? && params[:invoice][:id].present? && [params[:invoice][:id]].flatten || nil
    size = params[:size].presence || AnalyticsJob::DEFAULT
    _batch_id = params[:batch_id]

    if !ids.present?
      batch_id, jobs = AnalyticsJob.mark(current_company, 'Invoice', size, _batch_id)
      ids = jobs.keys
    end

    if ids.present?

      raise APIError.new(message: "Too many Ids requested. Please request for less or equal to #{AnalyticsJob::LIMIT} Ids", status: APIError::RecordInvalid, code: "API00052") if ids.uniq.size > AnalyticsJob::LIMIT
      invoices = Invoice.where("customer_id = ?  OR vendor_id = ? ", current_company_id, current_company_id)
      invoices = invoices.where(:id => ids.uniq).includes([:payments, :invoice_charge_line_items, events: [:event_location_facility], transport_orders: [:payments, :charge_line_items]])
      if invoices.present?
        parent_attributes = get_template
        render json: get_json_for_list(invoices, parent_attributes, batch_id, jobs)
      else
        render json: {invoices: [] }.as_json 
      end
    else 
      render json: {invoices: []}.as_json
    end


  end

  def get_template
    parent_attributes = [:id, :shipx_customer_id, :number, :invoice_date, :due_date, :status, :invoice_group]
    parent_attributes += [:shipper_id, :shipper_code, :shipper_name]
    parent_attributes += [:customer_id, :customer_code, :customer_name]
    parent_attributes += [:vendor_id, :vendor_code, :vendor_name]
    parent_attributes += [:prepared_at, :submitted_at, :closed_at, :revision_count]
    parent_attributes += [:vendor_facility_id, :vendor_facility_code, :vendor_facility_name]
    parent_attributes += [:vendor_city, :vendor_state, :vendor_address_full_text]
    parent_attributes += [:customer_facility_id, :customer_facility_code, :customer_facility_name]
    parent_attributes += [:customer_city, :customer_state, :customer_address_full_text]
    parent_attributes += [:additional_notes_1, :additional_notes_2, :additional_notes_3]
    parent_attributes += [:customer_ref_number, :customer_gst_number, :vendor_gst_number]
    parent_attributes += [:hsn_code, :hsn_description]
    parent_attributes += [:payment_type]
    parent_attributes += [:service_tax, :total_charge, :total_tds_paid, :total_advance_paid]
    parent_attributes += [:cost_center]

    return parent_attributes
  end

  def replace_hash_keys_array
    replace_hash_keys_array = []
    replace_hash_keys_array << ["vendor_city", "vendor_facility_city"]
    replace_hash_keys_array << ["vendor_state", "vendor_facility_state"]
    replace_hash_keys_array << ["vendor_address_full_text", "vendor_facility_address"]
    replace_hash_keys_array << ["customer_city", "customer_facility_city"]
    replace_hash_keys_array << ["customer_state", "customer_facility_state"]
    replace_hash_keys_array << ["customer_address_full_text", "customer_facility_address"]
    replace_hash_keys_array << ["service_tax", "total_tax"]
    replace_hash_keys_array
  end

  def get_json_for_list(invoices, parents_attributes, batch_id , jobs)
    Hash.new.tap do |hash|
      hash[:batch_id] = batch_id if batch_id.present?
      hash[:invoices] = invoices.map do |invoice|
        invoice_hash = invoice.as_json(only: {}, methods: parents_attributes, root: :invoice)

        replace_hash_keys_array.each do |_attr, _alias| 
          invoice_hash[:invoice][_alias] = invoice_hash[:invoice].delete(_attr.to_sym)
        end

        invoice_hash[:invoice][:analytics_id] = jobs[invoice.id].id if jobs.present?
        invoice_hash
      end
    end
  end

end
