class Integration::Analytics::InvoiceDetailsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :only => [:list] {|c| c.api_authorize_filter(:execute_analytics_apis) }

  def list
    ids= params[:invoice_detail].present? && params[:invoice_detail][:id].present? && [params[:invoice_detail][:id]].flatten || nil
    size = params[:size].presence || AnalyticsJob::DEFAULT
    _batch_id = params[:batch_id]

    if !ids.present?
      batch_id, jobs = AnalyticsJob.mark(current_company, 'InvoiceDetail', size, _batch_id)
      ids = jobs.keys
    end

    if ids.present?

      raise APIError.new(message: "Too many Ids requested. Please request for less or equal to #{AnalyticsJob::LIMIT} Ids", status: APIError::RecordInvalid, code: "API00052") if ids.uniq.size > AnalyticsJob::LIMIT
      invoice_details = TransportOrder.where("service_provider_id = ?  OR shipper_id = ? or consignor_company_id =? or consignee_company_id = ?", current_company_id, current_company_id, current_company_id, current_company_id)
      invoice_details = invoice_details.where(:id => ids.uniq)
      if invoice_details.present?
        parent_attributes = get_template
        render json: get_json_for_list(invoice_details, parent_attributes, batch_id, jobs)
      else
        render json: {invoice_details: [] }.as_json 
      end
    else 
      render json: {invoice_details: []}.as_json
    end


  end

  def get_template
    parent_attributes = [:id, :type, :sub_type, :bill_for_id, :bill_for_number, :invoice_id, :shipx_customer_id, :provision_date]
    parent_attributes += [:shipper_id, :shipper_code, :shipper_name]
    parent_attributes += [:service_provider_id, :service_provider_code, :service_provider_name]
    parent_attributes += [:invoice_customer_id, :invoice_customer_code, :invoice_customer_name]
    parent_attributes += [:invoice_vendor_id, :invoice_vendor_code, :invoice_vendor_name]
    parent_attributes += [:provided_service_name, :service_category_name, :spot]
    parent_attributes += [:contract_id, :contract_name]
    parent_attributes += [:total_charges, :currency, :charge_line_items_json]
    parent_attributes += [:invoice_eligible_date, :invoice_detail_status]
    parent_attributes += [:last_successful_reconciliation_state, :last_successful_reconciliation_date]
    parent_attributes += [:pod_attachments_count, :pod_attachments_verified_count, :pod_attachments_expected_count]
    parent_attributes += [:cgst_percentage, :sgst_percentage, :igst_percentage, :utgst_percentage]
    parent_attributes += [:cgst_amount, :sgst_amount, :igst_amount, :utgst_amount]
    parent_attributes += [:hsn_code, :hsn_description, :vehicle_number, :truck_category_name]
    parent_attributes += [:contents_products_display_name, :contents_products_description]
    parent_attributes += [:contents_products_categories]
    parent_attributes += [:is_compute_charge]
    parent_attributes += [:weight_per_cft_from_contract, :rating_freight_minimum_units, :rating_freight_minimum_unit_measure]
    parent_attributes += [:service_order_id, :service_order_number]
    parent_attributes += [:service_order_provided_for_id, :service_order_provided_for_number, :service_order_provided_for_type]
    parent_attributes += [:payment_method]
    parent_attributes += (1..20).map{|i| "invoice_details_analytics_refs#{i}".to_sym}
    parent_attributes += [:consignment_value, :actual_weight, :actual_weight_measure, :chargable_weight, :number_of_packages, :actual_chargeable_weight_measure, :delivery_ba_name]
    return parent_attributes
  end

  def get_json_for_list(invoice_details, parents_attributes, batch_id , jobs)
    Hash.new.tap do |hash|
      hash[:batch_id] = batch_id if batch_id.present?
      hash[:invoice_details] = invoice_details.map do |invoice_detail|
        invoice_detail_hash = invoice_detail.as_json(only: {}, methods: parents_attributes, root: :invoice_detail)
        invoice_detail_hash[:invoice_detail][:freight_charge] = invoice_detail.actual_freight_charge
        invoice_detail_hash[:invoice_detail][:confirmed] = !invoice_detail.respond_to?(:confirmed?) || invoice_detail.confirmed?
        invoice_detail_hash[:invoice_detail][:analytics_id] = jobs[invoice_detail.id].id if jobs.present?
        replace_hash_keys_array.each do |h|
          invoice_detail_hash[:invoice_detail][h[1]] = invoice_detail_hash[:invoice_detail].delete h[0].to_sym
        end
        invoice_detail_hash
      end
    end
  end

  def replace_hash_keys_array
    replace_hash_keys_array = []
    replace_hash_keys_array += (1..20).map{|i| ["invoice_details_analytics_refs#{i}", "ref#{i}"]}
    replace_hash_keys_array += [["actual_weight", "weight"], ["actual_weight_measure", "weight_measure"]]
  end

end
