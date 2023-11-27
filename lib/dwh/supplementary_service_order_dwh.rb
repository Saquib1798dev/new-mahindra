class SupplementaryServiceOrderDwh
  def self.list(jobs, chunk_size = 200)
    output = []
    preload_arr = [:executed_facility, :customer_facility,  :service_provider]
    preload_arr += [:provided_for, :customer, :service, :provided_service_option]
    preload_arr << {facility: [:area_office, :regional_office]}

    jobs.keys.each_slice(chunk_size).each do |ids|
      service_orders = SupplementaryServiceOrder.where(id: ids).preload(preload_arr).all
      if service_orders.present?
        service_orders.each do |service_order|
          service_order_hash = service_order.as_json(only: {}, methods: get_template, root: false)
          service_order_hash[:analytics_id] = jobs[service_order.id].id if jobs.present? && jobs[service_order.id].present?
          replace_hash_keys_array.each do |h|
            service_order_hash[h[1]] = service_order_hash.delete h[0].to_sym
          end
          output  << service_order_hash
        end
      end
    end
    output
  end

  def self.replace_hash_keys_array
    replace_hash_keys_array = (1..20).map{|i| ["analytics_ref#{i}".to_sym, "ref#{i}"]}
  end

  def self.get_template
    attributes = [:number, :provided_service_option_name, :id]
    attributes += [:company_id, :customer_id, :customer_code, :customer_name ]
    attributes += [:service_provider_id, :service_provider_code, :service_provider_name]
    attributes += [:executed_facility_id, :executed_facility_code, :executed_facility_name]
    attributes += [:customer_facility_id, :customer_facility_code, :customer_facility_name]
    attributes += [:vendor_supplementary_service_order_bill_id, :customer_supplementary_service_order_bill_id]
    attributes += [:provided_for_id, :provided_for_type, :provided_for_summary]
    attributes += [:cancelation_reason, :notes]
    attributes += [:customer_reference, :vendor_reference]
    attributes += [:provided_service_option_name, :facility_id, :facility_code]
    attributes += [:created_at, :start_date, :actual_completion_date, :requested_completion_date, :expected_completion_date]
    attributes += [:ref_1, :ref_2, :ref_3, :ref_4, :ref_5]
    attributes += [:area_office_id, :area_facility_code, :regional_office_id, :regional_facility_code, :status]
    attributes += (1..20).map{|i| "analytics_ref#{i}".to_sym }
  end
end
