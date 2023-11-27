module ReportsHelper

  def delivery_report_all_attrs
    DeliveryReport::REPORT_ATTRIBUTES + (DeliveryReport::DETAILED_ATTRIBUTES - DeliveryReport::REPORT_ATTRIBUTES)
  end

  def shipment_summary_all_attrs
    ShipmentSummaryReport::DETAILED_ATTRIBUTES
  end

  def inventory_audit_all_attrs
    InventoryAuditReport::REPORT_ATTRIBUTES + InventoryAuditReport::ADDITIONAL_ATTRIBUTES + 
          InventoryAuditReport::CONSIGNMENT_ATTRIBUTES + InventoryAuditReport::MANIFEST_ATTRIBUTES
  end

  def inventory_all_attrs
    InventoryReport::REPORT_ATTRIBUTES + InventoryReport::ADDITIONAL_ATTRIBUTES
  end

 def request_status_report_allowed_attrs
    RequestStatusReport::REPORT_ATTRIBUTES + RequestStatusReport::ADDITIONAL_ATTRIBUTES + RequestStatusReport::CONSIGNMENT_ATTRIBUTES + RequestStatusReport::ATTACHMENT_ATTRIBUTES
  end


  def encoded_template(params)
    ActiveSupport::JSON.encode(params)
  end

  def collection_list(class_name, param_name, options={})
    facilities = current_user.facility.is_primary? ? current_user.employed_by.branches : current_user.facilities
    #select_tag(name, options_for_select(company.branch_list), options.merge(:prompt => true))
    #select_tag(name, options_from_collection_for_select(company.branches, 'id', 'print_name', {:prompt => true}), options)
    collection_select(class_name, param_name, facilities, 'id', 'print_name',  options.merge(:prompt => true))
  end

  def print_criteria(criteria)
    out = safe_empty_string
    if criteria[:date_type].present?
      out << "<strong>Date Type:</strong> ".html_safe + criteria[:date_type].titleize #Safe
    end
    if criteria[:start_date].present?
      out << "; <strong>Start Date:</strong> ".html_safe + criteria[:start_date].to_s #Safe
    end
    if criteria[:end_date].present?
      out << "; <strong>End Date:</strong> ".html_safe + criteria[:end_date].to_s #Safe
    end
    if criteria[:branch_id].present? && (f = Facility.find_by_id(criteria[:branch_id])).present?
      out << "; <strong>Origin Branch:</strong> ".html_safe + f.print_name #Safe
    else
      out << "; <strong>Origin Branch:</strong> All branches".html_safe #Safe
    end
    if criteria[:mode].present?
      out << "; <strong>Mode:</strong> ".html_safe #Safe
      if criteria[:mode] == Lr::BOTH
        out << "Parcel, FTL"
      else
        out << criteria[:mode]
      end
    end
    out
  end


  def end_of_last_month
    Time.current.last_month.end_of_month.strftime("%b %d, %Y")
  end

  def beginning_of_last_month
    Time.current.last_month.beginning_of_month.strftime("%b %d, %Y")
  end

  def current_date
    #Time.current.strftime("%b %d, %Y")
    Time.current.strftime("%B %d, %Y")
  end

  # def enable_report_format_selection(form_name, curr_form)
  #   out = ""
  #   out << "<tr>"
  #   out << "<td style='padding-top:20px;'>Report Format</td>"
  #   out << "<td style='padding-top:20px;'>"
  #   out << radio_button(form_name, 'report_format', HTML_FORMAT, :checked => (curr_form.try(:report_format) == HTML_FORMAT), :id => 'html_format')
  #   out << " HTML "
  #   out << radio_button(form_name, 'report_format', CSV_FORMAT, :checked => (curr_form.try(:report_format) == CSV_FORMAT), :id => 'csv_format')
  #   out << " CSV</td></tr>"
  #   out << "<tr id='report_delivery_row' onclick='ShowHideDiv()'>"
  #   out << "<td style='padding-top:20px;'>Report Delivery</td>"
  #   out << "<td style='padding-top:20px;'>"
  #   out << radio_button(form_name, 'report_delivery', HTML_FORMAT, :checked => true, :id => 'run_now')
  #   out << " Run Now "
  #   if !['pl_report_form', 'vehicle_pl_report_form'].include?(form_name)
  #     out << "<span class='send_report'>"
  #     out << radio_button(form_name, 'report_delivery', SEND_REPORT, :checked => (curr_form.try(:report_format) == SEND_REPORT), :id => 'send_report')
  #     out << " Send Mail  </span><span class='hidden save_report'>"
  #   end
  #   out << radio_button(form_name, 'report_delivery', SAVE_REPORT, :checked => (curr_form.try(:report_format) == SAVE_REPORT), :id => 'save_report')
  #   out << " Save Report  </span>"
  #   out << "</td>"
  #   out << "</tr>"
  #   out.html_safe #Safe
  # end

  def enable_field_selector(form_name, curr_form, all_attr)
    out = ""
    out << "<p>"
    out << "<strong>Columns&nbsp;&nbsp;</strong><a id='field_toggler' href=\"javascript:toggle('field_toggler', 'field_selector');\">show</a>"
    out << "</p>"
    out << "<div id='field_selector' style='display: none'>"
    selected_attr = curr_form.try('selected_columns') || []
    out << "<table class='invisible_table'>"
    out << "<tr><td><h3>Available</h3></td><td>&nbsp;</td><td><h3>Selected</h3></td></tr>"

    out << "<tr>"
    out << "<td>"
    out << collection_select(form_name, :all_attr, all_attr - selected_attr, :to_s, :titleize, {}, {:size => 12, :multiple => 'multiple'})
    out << "</td>"

    out << "<td style='vertical-align: middle'>"
    out << link_to(image_tag('right.png', alt: "Right"), '#', :onclick=>"listbox_moveacross('#{form_name}_all_attr', '#{form_name}_selected_columns'); return false;")
    out << "<br/>"
    out << link_to(image_tag('left.png', alt: "Left"), '#', :onclick=>"listbox_moveacross('#{form_name}_selected_columns', '#{form_name}_all_attr'); return false;")
    out << "</td>"

    out << "<td>"
    out << collection_select(form_name, :selected_columns, selected_attr, :to_s, :titleize, {}, {:size => 12, :multiple => 'multiple'})
    out << "</td>"

    out << "<td style='vertical-align: middle'>"
    out << link_to(image_tag('up.png', alt: "Up"), '#', :onclick=>"listbox_move('#{form_name}_selected_columns', 'up'); return false;")
    out << "<br/>"
    out << link_to(image_tag('down.png', alt: "Down"), '#', :onclick=>"listbox_move('#{form_name}_selected_columns', 'down');  return false;")
    out << "</td>"

    out << "</tr>"
    out << "</table>"
    out << "<hr/>"
    out << "</div>"
    out.html_safe #Safe
  end

  def enable_sort(form_name, curr_form, sortable_attr)
    out=""
    out << "<p>"
    out << "<strong>Sorting&nbsp;&nbsp;</strong><a id='sort_toggler' href=\"javascript:toggle('sort_toggler', 'sort_by');\">show</a>"
    out << "</p>"
    out << "<div id='sort_by' style='display: none'>"
    out << "<table class='invisible_table'>"

    (1..3).each do |i|
      out << "<tr>"
      (i==1) ? out << "<td>First by</td>" : out << "<td>then by</td>"
      out << "<td>"
      selected_value = (curr_form.send "sort_#{i}_column").to_s
      selected_value = "" unless sortable_attr.include?(selected_value)

      out << collection_select(form_name, "sort_#{i}_column", sortable_attr, :to_s, :titleize,
                                    {:include_blank => true, :selected => selected_value}, {})
      out << "</td>"
      out << "<td>"
      out << collection_select(form_name, "sort_#{i}_order", SORT_SEQUENCE_OPTIONS, :to_s, :upcase,
                                    {:selected => (curr_form.send "sort_#{i}_order")}, {})
      out << "</td>"
      out << "</tr>"
    end

    out << "</table>"
    out << "<hr/>"
    out << "</div>"

    out.html_safe #Safe
  end

  def default_date_range
    'this_week'
  end

  def selected_date_type(form)
    form.try(:date_type) || DeliveryReportForm::DELIVERY_DATE
  end

  def selected_date_range(form)
    form.try(:date_range_type) || default_date_range
  end

  def generate_id_for_report_row (record, col1, col2, col3)
    String.new.tap do |id|
      [col1, col2, col3].each do |col|
        if col.present? && record.respond_to?(col)
          id.present? && id << "_"
          id << record.send(col)
        end
      end
      id.present? && id.gsub!(/^/, "id=")
    end
  end
end
