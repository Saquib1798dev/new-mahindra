class InvoiceDetailDwh

  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      invoice_details = TransportOrder.preload(:invoice, :service_provider, :shipper, :contract, :service,
                                 :provided_service_option, :truck_category, :provision_details).where(id: ids).all
      if invoice_details.present?
        invoice_details.each do |invoice_detail|
          invoice_detail_hash = invoice_detail.as_json(only: {}, methods: get_template, root: false)
          invoice_detail_hash[:analytics_id] = jobs[invoice_detail.id].id if jobs.present? && jobs[invoice_detail.id].present?
          invoice_detail_hash[:confirmed] = invoice_detail.confirmed?
          invoice_detail_hash[:freight_charge] = invoice_detail.actual_freight_charge

          replace_hash_keys_array.each do |h|
            invoice_detail_hash[h[1]] = invoice_detail_hash.delete h[0].to_sym
          end
          output << invoice_detail_hash
        end
      end
    end
    output
  end

  def self.get_template
    parent_attributes = [:id, :type, :sub_type, :bill_for_id, :bill_for_number, :invoice_id, :shipx_customer_id, :provision_date ]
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

  def self.replace_hash_keys_array
    replace_hash_keys_array = []
    replace_hash_keys_array += (1..20).map{|i| ["invoice_details_analytics_refs#{i}", "ref#{i}"]}
    replace_hash_keys_array += [["actual_weight", "weight"], ["actual_weight_measure", "weight_measure"]]
  end

end
