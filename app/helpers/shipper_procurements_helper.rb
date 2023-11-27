module ShipperProcurementsHelper
  def procurement_request_document_action(procurement_request)
    if procurement_request.is_booked && procurement_request.challan.blank?
      link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Generate LR/VHC', :class => 'tipsy_tag') , new_procurement_challan_path(procurement_request.booked_response))
    elsif procurement_request.challan.present?
      link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'See LR/VHC Generated', :class => 'tipsy_tag') , procurement_challan_path(procurement_request.booked_response, procurement_request.challan))
    end
  end
end
