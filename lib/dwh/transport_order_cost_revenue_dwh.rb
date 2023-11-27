class TransportOrderCostRevenueDwh
  def self.list(jobs, chunk_size=200)
    output = []
    jobs.keys.each_slice(chunk_size) do |ids|
      cost_revenues = TransportOrderCostRevenue.preload(:shipper, :cost_service_provider, :revenue_service_provider).where(id: ids).all
      if cost_revenues.present?
        cost_revenues.each do |cr|
          cr_hash = cr.as_json(only: {}, methods: get_template, root: false)
          cr_hash[:analytics_id] = jobs[cr.id].id if jobs.present? && jobs[cr.id].present?
          output << cr_hash
        end
      end
    end
    output
  end

  def self.get_template
    parent_attributes = [:id, :cost_contributer_id, :revenue_contributer_id]
    parent_attributes += [:cost_contributer_type, :revenue_contributer_type]
    parent_attributes += [:cost_contributer_number, :revenue_contributer_number]
    parent_attributes += [:shipx_customer_id, :shipx_customer_name]
    parent_attributes += [:cost_service_provider_id, :cost_service_provider_name, :cost_service_provider_code]
    parent_attributes += [:revenue_service_provider_id, :revenue_service_provider_name, :revenue_service_provider_code]
    parent_attributes += [:shipper_id, :shipper_name, :shipper_code]
    parent_attributes += [:cost_percentage, :revenue_percentage]
    parent_attributes += [:is_pickup, :is_line_haul, :is_delivery, :is_feeder, :is_service]
    parent_attributes += [:created_at, :updated_at]
  end

end
