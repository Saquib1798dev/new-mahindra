class ConsignmentInvoiceDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      consignment_invoices = ConsignmentInvoice.preload(:shipper, :lr).where(id: ids).all
      if consignment_invoices.present?
        consignment_invoices.each do |ci|
          ci_hash = ci.as_json(only: {}, methods: get_template, root: false)
          ci_hash[:analytics_id] = jobs[ci.id].id if jobs.present? && jobs[ci.id].present?
          replace_hash_keys_array.each do |h|
            ci_hash[h[1]] = ci_hash.delete h[0].to_sym
          end
          output << ci_hash
        end
      end
    end
    output
  end

  def self.replace_hash_keys_array
    replace_hash_keys_array = (1..20).map{|i| ["analytics_ref#{i}".to_sym, "ref#{i}"]}
  end

  def self.get_template
    parent_attributes = [:id, :lr_id, :lr_number, :delivery_order_number]
    parent_attributes += [:shipper_id, :shipper_name, :shipper_code]
    parent_attributes += [:shipx_customer_id, :shipx_customer_name]
    parent_attributes += [:invoice_number, :invoice_date, :invoice_value]
    parent_attributes += [:eway_bill_number, :consolidate_eway_bill_number, :eway_bill_expiry_date]
    parent_attributes += [:eway_bill_status, :exempt_eway_bill_process]
    parent_attributes += [:weight, :weight_measure, :volumetric_weight, :volumetric_weight_measure]
    parent_attributes += [:cod_amount, :pickable_units, :added_by]
    parent_attributes += [:additional_ref_json]
    parent_attributes += (1..20).map{|i| "analytics_ref#{i}".to_sym}
  end

end
