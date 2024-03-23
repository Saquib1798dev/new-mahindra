class BelDwhAdditionalRef                                                                                                                            
  BEL_COMPANY_ID = 208254

  def ch_analytical_refs(ch)
    return unless ch.requestable.present? && ch.requestable.shipper_id.to_i == BEL_COMPANY_ID && ch.requestable.service_provider_id.to_i == 2
    req = ch.requestable
    ref_1_max_value = ch.fetch_lrs.map(&:ref1).reject(&:blank?).group_by { |n| n }.values.max_by(&:size).try(:last)
    indent_trucks = req.number_of_trucks_required if req.respond_to?(:number_of_trucks_required)
    {
      analytics_ref3: ref_1_max_value,
      analytics_ref11: indent_trucks
    }
  end

  def ci_analytical_refs(ci)
    {
      analytics_ref16: Proc.new {|ci| ci.additional_ref_data["order_date"]},
      analytics_ref1: Proc.new {|ci| ci.additional_ref_data["order_no"]},
      analytics_ref5: Proc.new {|ci| ci.additional_ref_with_config.try(:[], "pallet").try(:[], "value")}
    }
  end

#  def custom_analytical_refs(lr)
#    lr_analytical_refs(lr)
#  end

  def lr_analytical_refs(lr)
    # Values can be constant, method, Proc.
    # analytics_ref1 and analytics_ref2 will override system ref1 and ref2 in dwh. Be double careful in overriding that.
    # analytics_ref1-analytics_ref10 is string(255)
    # analytics_ref11-analytics_ref15 is decimal(12,3)
    # analytics_ref16-analytics_ref20 is timestampz.
    service_lane_transit_days = lr.service_lane.present? ? lr.service_lane.lane_services.detect{|ls| ls.provided_service_option_id == lr.provided_service_option_id}.try(:transit_days) : nil

    {  
      analytics_ref3: :delivered_with_exception,
      analytics_ref4: Proc.new {|e| get_region_name(e.consignor_state.try(:downcase)) }, 
      analytics_ref5: Proc.new {|e| get_region_name(e.consignee_state.try(:downcase)) }, 
      analytics_ref11: service_lane_transit_days,
      analytics_ref16: Proc.new {|e| e.transport_order_extension.try(:appointment_slot_date) }
    }  
  end

  def is_state_inside_region?(state_name, _region)
   region = Region.where(name: "BEL-#{_region.upcase}").last
   states = region.present? ? region.states.map(&:downcase) : [] 
   return _region if states.include?(state_name)
  end

  def get_region_name(state_name)
   is_state_inside_region?(state_name, 'north').presence || 
     is_state_inside_region?(state_name, 'south').presence || 
     is_state_inside_region?(state_name, 'east').presence || is_state_inside_region?(state_name, 'west').presence
  end

  def custom_invoice_details_analytics_refs(transport_order)
          {analytics_ref5: transport_order.try(:provision_details).last.try(:ref4), analytics_ref6: transport_order.try(:provision_details).last.try(:ref5)}
   end

end
