module VendorCodeRangesHelper
  def path_to_vendor_code_ranges
    @facility.present? ? vendor_code_ranges_path(facility_id: @facility.id) : 
                            vendor_code_ranges_path(company_id: @company.try(:id))
  end

  def path_to_vendor_code_range
    @facility.present? ? vendor_code_range_path(facility_id: @facility.id) : 
                           vendor_code_range_path(company_id: @company.try(:id))
  end

  def link_to_vendor_code_range_cancel_button
    if @facility.present?
      link_to content_tag(:span, 'Cancel'), facility_path(@facility), :class => 'button'
    else
        link_to content_tag(:span, 'Cancel'), vendor_code_ranges_path(company_id: @company, disabled: @vendor_code_range.is_disabled), :class => 'button'
    end
  end
  
  def link_to_vendor_code_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_vendor_code_range, class: 'button', method: :delete, confirm: "Delete Trip Range?"
  end
end

