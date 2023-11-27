module CustomRangesHelper
  def path_to_custom_ranges
    @facility.present? ? custom_ranges_path(facility_id: @facility.id) : 
                            custom_ranges_path(company_id: @company.try(:id))
  end

  def path_to_custom_range
    @facility.present? ? custom_range_path(facility_id: @facility.id) : 
                            custom_range_path(company_id: @company.try(:id))
  end

  def link_to_custom_range_cancel_button
    if @facility.present?
      link_to content_tag(:span, 'Cancel'), facility_path(@facility), :class => 'button'
    else
      link_to content_tag(:span, 'Cancel'), custom_ranges_path(company_id: @company, disabled: @custom_range.is_disabled), :class => 'button'
    end
  end
  
  def link_to_custom_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_custom_range, class: 'button', method: :delete, confirm: "Delete Trip Range?"
  end
end

