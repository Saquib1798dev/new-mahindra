class QuoteDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      quotes = Quote.preload(:consignor_company,
                                 :consignee_company, :truck_category, :events).where(id: ids).all
      if quotes.present?
        quotes.each do |quote|
          quote_hash = quote.as_json(only: {}, methods: get_template, root: false)
          quote_hash[:analytics_id] = jobs[quote.id].id if jobs.present? && jobs[quote.id].present?
          output << quote_hash
        end
      end
    end
    output
  end

  def self.get_template
    parent_attributes = [:id, :shipx_customer_id, :shipx_customer_name, :number, :mode, :readable_status, :is_booked, :invoice_number]
    parent_attributes += [:type, :pickup_request_type, :system_request_type]
    parent_attributes += [:requester_id, :pickup_requested_at, :requestable_id, :requestable_type, :ready_for_pickup_at, :created_at, :creator_id]
    parent_attributes += [:truck_category_id, :truck_category_name, :number_of_trucks_required]
    parent_attributes += [:service_option_name, :service_option_id]
    parent_attributes += [:chargable_weight, :weight_measure, :volumetric_weight, :consignment_value, :payment_mode]
    parent_attributes += [:consignor_company_id, :consignor_company_name, :origin_facility_id, :origin_city, :origin_state, :consignor_address_text]
    parent_attributes += [:consignee_company_id, :consignee_company_name, :destination_facility_id, :destination_city, :destination_state, :consignee_address_text]
    return parent_attributes
  end
end
