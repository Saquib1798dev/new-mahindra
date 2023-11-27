class InvoiceDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      invoices = Invoice.preload(:customer, :vendor, :customer_facility, :vendor_facility,
                                 :payments).where(id: ids).all
      if invoices.present?
        invoices.each do |invoice|
          invoice_hash = invoice.as_json(only: {}, methods: get_template, root: false)
          invoice_hash[:analytics_id] = jobs[invoice.id].id if jobs.present? && jobs[invoice.id].present?
          replace_hash_keys_array.each do |_attr, _alias|
            invoice_hash[_alias] = invoice_hash.delete _attr.to_sym
          end
          output << invoice_hash
        end
      end
    end
    output
  end

  def self.get_template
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

  def self.replace_hash_keys_array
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

end
