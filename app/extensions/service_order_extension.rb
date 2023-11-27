class ServiceOrderExtension
    def get_service_order_cost_contributors(attrs)
       transport_orders = ManifestLr.joins(:lr).where(transport_orders: {service_provider_id: attrs[:supplementary_service_order].company_id}).where("unloaded_at >= ? and unloaded_at_facility_id = ? or loaded_at >= ? and loaded_at_facility_id = ?",Date.today.at_beginning_of_week, attrs[:supplementary_service_order].facility_id,Date.today.at_beginning_of_week, attrs[:supplementary_service_order].facility_id).map(&:lr)
       applicable_to_ids = Hash[transport_orders.collect { |to| [to.id, to.weight_in_kgs.to_f]  }]
       applicable_to_ids
    end
end