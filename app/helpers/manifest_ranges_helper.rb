module ManifestRangesHelper
  def path_to_manifest_ranges
    @facility.present? ? manifest_ranges_path(facility_id: @facility.id) : 
                            manifest_ranges_path(company_id: @company.try(:id))
  end

  def path_to_manifest_range
    @facility.present? ? manifest_range_path(facility_id: @facility.id) : 
                            manifest_range_path(company_id: @company.try(:id))
  end

  def link_to_manifest_range_cancel_button
    if @facility.present?
      link_to content_tag(:span, 'Cancel'), facility_path(@facility), :class => 'button'
    else
      link_to content_tag(:span, 'Cancel'),manifest_ranges_path(company_id: @company.try(:id), disabled: @manifest_range.is_disabled), :class => 'button'
    end
  end
  
  def link_to_manifest_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_manifest_range, class: 'button', method: :delete, confirm: "Delete Trip Range?"
  end
end

