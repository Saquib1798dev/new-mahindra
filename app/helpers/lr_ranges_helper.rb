module LrRangesHelper
  def path_to_lr_ranges
    @facility.present? ? lr_ranges_path(facility_id: @facility.id) : 
                            lr_ranges_path(company_id: @company.try(:id), disabled: @lr_range.is_disabled)
  end

  def path_to_lr_range
    @facility.present? ? lr_range_path(facility_id: @facility.id) : 
                            lr_range_path(company_id: @company.try(:id))
  end

  def link_to_lr_range_cancel_button
    link_to content_tag(:span, 'Cancel'), path_to_lr_ranges, :class => 'button'
    #TODO: Need to add partner path?
  end
  
  def link_to_lr_range_delete_button
    link_to  content_tag(:span, 'Delete'), path_to_lr_range, class: 'button', method: :delete, confirm: "Delete LR Range?"
  end
end
