module SealRangesHelper
  def path_to_seal_ranges
    @facility.present? ? seal_ranges_path(facility_id: @facility.id) : 
                            seal_ranges_path(company_id: @company.try(:id), disabled: @seal_range.is_disabled)
  end

  def path_to_seal_range
    @facility.present? ? seal_range_path(facility_id: @facility.id) : 
                            seal_range_path(company_id: @company.try(:id))
  end

  def link_to_seal_range_cancel_button
    link_to content_tag(:span, 'Cancel'), path_to_seal_ranges, :class => 'button'
  end

  def link_to_seal_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_seal_range, class: 'button', method: :delete, confirm: "Delete Seal Range?"
  end
end
