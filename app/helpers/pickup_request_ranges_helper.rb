module PickupRequestRangesHelper
  def path_to_pickup_request_ranges
    @facility.present? ? pickup_request_ranges_path(facility_id: @facility.id) : 
                            pickup_request_ranges_path(company_id: @company.try(:id))
  end

  def path_to_pickup_request_range
    @facility.present? ? pickup_request_range_path(facility_id: @facility.id) : 
                            pickup_request_range_path(company_id: @company.try(:id))
  end

  def link_to_pickup_request_range_cancel_button
    if @facility.present?
      link_to content_tag(:span, 'Cancel'), facility_path(@facility), :class => 'button'
    else
      link_to content_tag(:span, 'Cancel'), pickup_request_ranges_path(company_id: @company.try(:id), disabled: @pr_range.is_disabled), :class => 'button'
    end
  end
  
  def link_to_pickup_request_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_pickup_request_range, class: 'button', method: :delete, confirm: "Delete Trip Range?"
  end
end

