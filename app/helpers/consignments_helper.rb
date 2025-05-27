module ConsignmentsHelper
  def can_user_edit_invoice_number?
  (@consignment.delivered? && @current_user.is_management?) ||
    (!@consignment.closed? && (can_edit_consignment_deponds_dispatch?(@consignment) || can_edit_invoice_number?(@consignment)))
  end

  def can_user_edit_do_number?
    (!@consignment.closed? && (can_edit_consignment_deponds_dispatch?(@consignment)))
  end

  def can_user_edit_ref_after_delivery?
    @consignment.delivered? && can_edit_consignment?(@consignment) && has_privilege?(:can_edit_ref_after_delivery)
  end

  def check_for_dispatch(consignment)
    !(consignment.outsourced? && consignment.secondary_transport_order.present? && consignment.secondary_transport_order.service_provider.shipx_customer?)
  end

  def add_lr_content_link(form, bottom=false,record_internal=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'lr_content_0' : 'lr_contents_table'
    form.fields_for :lr_contents, form.object.lr_contents.build, :child_index => 'NEW_RECORD' do |content_form|
      link_to_function '+ add item', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/consignments/added_lr_content', locals: { content_form: content_form ,record_internal: record_internal}))}');", id: 'add_item_button', :data => { :foo => render(partial: '/consignments/added_lr_content', locals: { content_form: content_form ,record_internal: record_internal})}
    end
  end

  def add_mobile_lr_content_link(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'mobile_lr_content_0' : 'mobile_lr_contents_table'
    form.fields_for :lr_contents, form.object.lr_contents.build, :child_index => 'NEW_RECORD' do |content_form|
      link_to_function '+ add item', "$('##{element}').#{position}('#{escape_javascript(render(partial: 'mobile2/common/added_lr_content', locals: { content_form: content_form}))}');", id: 'add_item_button', :data => { :foo => render(partial: 'mobile2/common/added_lr_content', locals: { content_form: content_form})}
    end
  end

  def add_lr_invoice_link(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'lr_invoice_contents_table_0' : 'lr_invoice_contents_table'
    form.fields_for :consignment_invoice, form.object.consignment_invoice.build, :child_index => 'NEW_RECORD' do |invoice_form|
      link_to_function '+ add invoice', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/consignments/added_invoice_contents', locals: { content_form: invoice_form }))}');", id: 'added_invoice_button'
    end
  end

  def add_lr_invoice_link_on_manifest_mobile2(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'lr_invoice_contents_table_0' : 'lr_invoice_contents_table'
    form.fields_for :consignment_invoice, form.object.consignment_invoice.build, :child_index => 'NEW_RECORD' do |invoice_form|
      link_to_function '+ add invoice', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/mobile2/manifests/added_invoice_contents', locals: { invoice_form: invoice_form }))}');", id: 'added_invoice_button'
    end
  end

  def add_lr_invoice_link_on_dispatch_mobile2(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'lr_invoice_contents_table_0' : 'lr_invoice_contents_table'
    form.fields_for :consignment_invoice, form.object.consignment_invoice.build, :child_index => 'NEW_RECORD' do |invoice_form|
      link_to_function '+ add invoice', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/mobile2/loading_supervisors/added_invoice_contents', locals: { invoice_form: invoice_form }))}');", id: 'added_invoice_button'
    end
  end

  def add_barcoded_item_link(form)
    form.fields_for :barcoded_items, form.object.barcoded_items.build, :child_index => 'NEW_RECORD' do |item_form|
      link_to_function '+ add', "$('#barcoded_item_table').append('#{escape_javascript(render(partial: '/consignments/added_barcoded_item', locals: { item_form: item_form }))}');"
    end
  end

  def add_lr_link(form, bottom=false)
    position = bottom ? 'before' : 'append'
    element = bottom ? 'lr_table_0' : 'lrs_table'
    form.fields_for :lrs, Lr.build_lr_from_quote(form.object), :child_index => 'NEW_RECORD' do |f|
      link_to_function '+ add consignment', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/lrs/add_lr', locals: { f: f }))}');", id: 'added_lr_button'
    end
  end

  def setup_consignment(lr)
    lr.tap { |lr|
      lr.number = lr.read_attribute(:number) #Rails6 number fetching from "def number" method so forcely mentioned
      lr.lr_contents.build if lr.lr_contents.blank?
    }
  end

  def setup_consignment_for_delivery(lr)
    lr.tap { |lr|
      lr.lr_contents.each do |content|
        if content.units_delivered.blank?
          content.units_delivered = content.units
          content.units_damaged = 0
        end
      end
    }
  end

  def number_of_barcodes(barcode_str)
    if barcode_str.present?
      barcodes = barcode_str.split("-")
      if barcodes.size == 1
        1
      elsif barcodes.size == 2
        (barcodes[1].to_i - barcodes[0].to_i).abs
      else
        "Wrong format, error"
      end
    end
  end

  def setup_facility_pair(facility_pair, consignment)
    facility_pair.tap { |facility_pair|
      if facility_pair.blank?
        facility_pair = FacilityPair.new(:origin_coordinate_id      => consignment.serving_facility_at_origin.try(:coordinate).try(:id),
                                         :destination_coordinate_id => consignment.serving_facility_at_destination.try(:coordinate).try(:id),
                                         :service_provider_id       => consignment.service_provider_id)
      end
    }
  end

  def consignment_index_column_width
    if shipper?
      9
    elsif service_provider?
      11
    end
  end

  def name(consignment, consignor_or_consignee=:consignor)
    method_name = consignor_or_consignee == :consignor ? :consignor_display_name :  :consignee_display_name
    consignment.try(method_name)
  end

  def load_type_icon(is_partial_load, transportation_mode, service_option)
    if is_partial_load && transportation_mode == Service::TRANSPORT_MODE_ROAD
      image_tag("box.png", :alt => 'Partial', :title => "#{service_option}", class: 'tipsy_tag_html')
    elsif transportation_mode == Service::TRANSPORT_MODE_AIR
      image_tag("plane-icon.png", :alt => 'Air', :title => "#{service_option}", class: 'tipsy_tag_html')
    elsif transportation_mode == Service::TRANSPORT_MODE_SHIP
      image_tag("ship-icon.png", :alt => 'Ship', :title => "#{service_option}", class: 'tipsy_tag_html')
    elsif transportation_mode == Service::TRANSPORT_MODE_RAIL
      image_tag("rail-icon.png", :alt => 'Rail', :title => "#{service_option}", class: 'tipsy_tag_html') 
    else
      image_tag("truck_small.png", :alt => 'Truck', :title => "#{service_option}", class: 'tipsy_tag_html')
    end
  end

  def render_table_row(column_value, column_name="", last_column = nil, id_value = '')

    if last_column.present?
        content_tag(:tr, content_tag(:td, column_name.to_s) + content_tag(:td, column_value.to_s) + last_column, :id=>"#{id_value}")
    else
        content_tag(:tr, content_tag(:td, column_name.to_s) + content_tag(:td, column_value.to_s), :id=>"#{id_value}")
    end
  end

  def render_table_value(column_value, column_name="", print_blank = false, id_value = nil)
      if id_value.present?
        content_tag(:tr, content_tag(:td, column_name.to_s) + content_tag(:td, column_value.to_s, :id=>"#{id_value}"))
      else
        content_tag(:tr, content_tag(:td, column_name.to_s) + content_tag(:td, column_value.to_s))
      end
  end

  def render_p_value(column_value, column_name="", print_blank = false)
    if print_blank || column_value.present?
      if column_name.present?
        content_tag(:p, content_tag(:strong, "#{column_name}: ") +  column_value.to_s)
      else
        content_tag(:p, column_value.to_s)
      end
    end
  end

  def deliveries_action?
    #params[:action] == 'deliveries'
    @from && @from == 'deliveries'
  end

  def status(consignment)
    status = consignment.state.humanize
    # image_tag(status+'.png', :title => status.humanize, :class => 'tipsy_tag', :alt => status.humanize)
    #
    #link_to(events_count,  consignment_path(consignment), :class => 'event_count') + "<br />" +
    #consignment.state.humanize
    #link_to(events_count,  consignment_path(consignment), :class => 'event_count') + "<br />" +
    #consignment.state.humanize
  end

  def consignment_events_link(consignment)
    events_count = consignment.all_events(current_user).size
    if events_count > 0
      # "<span class='small'>"+link_to(events_count,  consignment_path(consignment), :class => 'strong event_count') + pluralize(events_count, 'message')[/\s\w+$/] + "</span>"
      link_to(events_count,  consignment_path(consignment), :class => 'strong tipsy_tag event_count', :title => "#{events_count} events")
    end
  end

  def cancel_secondary_link(consignment)
    if consignment.can_cancel_secondary?
        facebox_link_to image_tag("reassign.png", :alt => "Cancel secondary", :title => "Cancel secondary", :class => "tipsy_tag"), :url => cancel_secondary_form_consignment_path(consignment), :method => :get
    end
  end

  def record_events_link(consignment)
    if permitted_to?(:record_event, :consignments)
      facebox_link_to(image_tag('write.png', :alt => 'Record Event', :title => 'Record Event', :class => 'tipsy_tag'), :url => record_event_consignment_path(consignment), :method => :get)
    end
  end

  def dispatch_events_link(consignment)
    if consignment.first_step_lr_errors.present?
      image_tag('right.png', :alt => 'Dispatch', :title => consignment.first_step_lr_errors.join(', '), :class => 'tipsy_tag')
    else
      facebox_link_to(image_tag('right.png', :alt => 'Dispatch', :title => 'Dispatch', :class => 'tipsy_tag') , :url => dispatch_form_consignment_path(consignment), :method => :get)
    end
  end

  def pod_download_link(consignment)
    attachment = consignment.pod_attachment
    if attachment.present?
      link_to image_tag('down.png', :alt => 'Pod Attachment', :title => "Downloal Pod Attachment", :class => 'tipsy_tag', :id => 'lr_pod_attachment'), attachment.document.url, download: ""
    end
  end

  def show_address(consignment, type=Lr::CONSIGNOR)
    str = ""
    if type == Lr::CONSIGNOR
      if consignment.serving_facility_at_origin.try(:name).present?
        str << "[#{consignment.serving_facility_at_origin.name}], "
      end
      str << consignment.area_and_city(type)
    else
      if consignment.serving_facility_at_destination.try(:name).present?
        str << "[#{consignment.serving_facility_at_destination.name}], "
      end
      str << consignment.area_and_city(type)
    end
    str
  end

  def default_delivery_location(consignment)
    if consignment.is_drop_to_door == true
      if consignment.consignee_address.present?
        consignment.consignee_address.show_name(current_company.id)
      else
        consignment.area_and_city(Lr::CONSIGNEE)
      end
    else
      consignment.serving_facility_at_destination.try(:print_name)
    end
  end

  def shortage_or_damaged_text(consignment)
   hash = consignment.number_of_damaged_and_short_packages
   n_damaged = hash[Lr::DAMAGED]
   n_short   = hash[Lr::SHORT]
   "#{pluralize(n_damaged, 'item')} damaged and #{pluralize(n_short, 'item')} short"
  end

  def truck_details(model)
    if model.truck_category.present?
      " - #{model.truck_category.name}"
    end
  end

  def consignment_procurement_link(consignment, show_reassign=true)
    if service_provider? &&
         ( has_privilege?(:procure_against_consignment) || has_privilege?(:create_challan_against_consignment) || has_privilege?(:create_challan_against_internal_consignment))
      safe_empty_string.tap do |out|
        if consignment.show_procure?(current_user) && consignment.still_to_be_procured? && can_show_procure_in_ba_login?
          if consignment.internal? ? has_privilege?(:create_challan_against_internal_consignment) : has_privilege?(:create_challan_against_consignment)
            out << link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => 'Create Challan Now', :class => 'tipsy_tag'), 
                                                                      new_challan_now_path(requestable_params(consignment)))
          end
          if has_privilege?(:procure_against_consignment)
           out << link_to(image_tag('procure.png', :alt => 'Procure', :title => 'Procure', :class => 'tipsy_tag'),
                                                                procurements_path(requestable_params(consignment)),{:class=>"hide_link",:id=>'procure_link'} )
           out << ajax_loader_image
          end

        elsif consignment.secondary_transport_order
           out << link_to(image_tag('document.png', :alt => 'LR/VHC/VO', :title => 'See LR/VHC/VO Generated', :class => 'tipsy_tag'),
                                                                      procurement_challan_path(consignment.procurement_response, consignment.secondary_transport_order))
        elsif consignment.booked_procurement_response
           out << link_to(image_tag('document.png', :alt => 'LR/VHC/VO', :title => 'Generate LR/VHC/VO', :class => 'tipsy_tag'),
                                                                      new_procurement_challan_path(consignment.booked_procurement_response))
        end
        if show_reassign && permitted_to?(:service_provider_reassignment, :consignments) && consignment.can_reassign_procurement?(current_user) && !consignment.outsourced? && !consignment.challan.try(:payment_recorded?) && consignment.challan&.holds.blank?
          out << facebox_link_to(image_tag('reassign.png', :alt => 'Reject', :title => 'Reject booking', :class => 'tipsy_tag'),
                                                        :url => reject_booked_response_quote_path(consignment.procurement_request), :method => :get)
        end
      end
    end
  end

  def can_show_procure_in_ba_login?
    current_company.shipx_customer?
  end

  def consignment_record_deps_incident_link(consignment)
    if has_privilege?(:manage_deps) && consignment.can_record_deps_excess?
      link_to image_tag('record_deps.png', :alt => 'Record DEPS Incident', :title => 'Record DEPS Incident', :class => 'tipsy_tag'), deps_incident_form_consignment_path(consignment)
    end
  end

  def last_manifest_number(consignment)
    if consignment.present?
      manifest_id, manifest_number = consignment.last_manifest
      if manifest_number.present?
        tag(:br) + link_to(h(manifest_number), manifest_path(manifest_id))
      end
    end
  end

  def consignment_back_path
    case @from
    when DELIVERIES
      deliveries_consignments_path
    when 'challans'
      challans_manifests_path
    else
      consignments_path
    end
  end

  def lr_content_id_if_not_new(lr_content)
    lr_content.new_record? ? "" : "id=lr_content_#{lr_content.id}"
  end

  def consignment_invoice_id_if_not_new(consignment_invoice)
    consignment_invoice.new_record? ? "" : "id=consignment_invoice_#{consignment_invoice.id}"
  end

  def lr_id_if_not_new(lr)
    lr.new_record? ? "" : "id=lr_#{lr.id}"
  end

  def barcoded_item_id_if_not_new(barcoded_item)
    barcoded_item.new_record? ? "" : "id='barcoded_item_#{barcoded_item.id}'"
  end

  def build_empty_lr_content_if_required(lr)
    last_content = lr.lr_contents.last
    if last_content.blank?
      last_content = lr.lr_contents.build
    elsif last_content.new_record? && last_content.product_name.present?
      last_content = lr.lr_contents.build
    else
      last_content = lr.lr_contents.build
    end
    last_content
  end

  def auto_generate_lr_number_for(company)
    (company.present? && company.allow_draft_consignment?) ? false : true
  end

  def shipper_view?
    shipper? || @from == 'challans'
  end

  def service_provider_view?
    service_provider? && @from != 'challans'
  end

  def chargeable_list(consignment)
    consignment.chargeable_list
  end

  def show_consignment_payments_link(consignment)
    return nil unless consignment.payment_enabled?
    return nil if consignment.is_master_to_pay? || consignment.is_prepaid_lr?
    chargeable_list(consignment).map { |chargeable|
      if (has_privilege?(:manage_receipts) || has_privilege?(:record_receipts)) && chargeable.edit_charge?
          link_to image_tag('payment.png', :alt => 'Payments', :title => 'Record Receipt', :class => 'tipsy_tag') ,  show_advance_paid_charges_path(chargeable_params(chargeable))
      elsif permitted_to?(:view, :charges)
        link_to image_tag('payment.png', :alt => 'Charges', :title => 'Show Receipt', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
      end
    }.safe_join_for_html(' ')
  end

  # def show_consignment_charges_link(consignment)
  #   chargeable_list(consignment).map { |chargeable|
  #     if (has_privilege?(:edit_lr_charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable)) && chargeable.edit_charge?
  #         link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Edit Charges', :class => 'tipsy_tag') , multi_edit_charges_path(chargeable_params(chargeable))
  #     elsif permitted_to?(:view, :charges) || can_view_charges_for_prepaid_or_to_pay(chargeable)
  #       link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Show Charges', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
  #     end
  #   }.safe_join_for_html(' ')
  # end

  def show_consignment_charges_link(consignment)
    if consignment&.manifests&.first&.lane&.company_group_id.present?
      Rails.logger.info "=======show_consignment_charges_link==== if method: #{consignment}"
      chargeable = consignment
      if (has_privilege?(:edit_lr_charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable)) && chargeable.edit_charge?
          link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Edit Charges', :class => 'tipsy_tag') , multi_edit_charges_path(chargeable_params(chargeable))
      elsif permitted_to?(:view, :charges) || can_view_charges_for_prepaid_or_to_pay(chargeable)
        link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Show Charges', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
      end
    else
      Rails.logger.info "=======show_consignment_charges_link====else method: #{consignment}"
      chargeable_list(consignment).map { |chargeable|
        if (has_privilege?(:edit_lr_charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable)) && chargeable.edit_charge?
            link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Edit Charges', :class => 'tipsy_tag') , multi_edit_charges_path(chargeable_params(chargeable))
        elsif permitted_to?(:view, :charges) || can_view_charges_for_prepaid_or_to_pay(chargeable)
          link_to image_tag(currency_symbol(current_user), :alt => 'Charges', :title => 'Show Charges', :class => 'tipsy_tag') , multi_show_charges_path(chargeable_params(chargeable))
        end
      }.safe_join_for_html(' ')
    end
  end

  def consignment_provision_link(consignment)
    chargeable_list(consignment).map { |chargeable|
      if has_privilege?(:view_provision_dashboard) && (has_privilege?(:edit_lr_charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable))
        if !chargeable.service_provider.shipx_customer? && chargeable.shipper.shipx_customer?
          link_to image_tag("record_pickup.png", :alt => "Provision Details", :title => "Provision Details", :class => 'tipsy_tag'), provision_details_path(transport_order: chargeable,type: "Cost"),target: :_blank
        elsif chargeable.service_provider.shipx_customer? && !chargeable.shipper.shipx_customer?
          link_to image_tag("record_pickup.png", :alt => "Provision Details", :title => "Provision Details", :class => 'tipsy_tag'), provision_details_path(transport_order: chargeable,type: "Revenue"),target: :_blank
        end 
      end 
    }.safe_join_for_html(' ')
  end

  def can_view_charges_for_prepaid_or_to_pay(consignment)
     consignment.try(:is_prepaid_or_to_pay_lr?) && has_privilege?(:view_charges_for_prepaid_or_to_pay)
  end

  def can_edit_charges_for_prepaid_or_to_pay(consignment)
     consignment.try(:is_prepaid_or_to_pay_lr?) && has_privilege?(:edit_charges_for_prepaid_or_to_pay)
  end

  def show_chargeable_link(consignment)
    chargeable_list(consignment).reject{|e| e == consignment}.map { |chargeable|
      if !chargeable.automatic_charge_computation_required? && (has_privilege?(:edit_lr_charges) ||  permitted_to?(:view, :charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable) || can_view_charges_for_prepaid_or_to_pay(chargeable) )
        content_tag("span" , chargeable.transport_order_reference).concat content_tag(:span, " *", {class: "crimson tipsy_tag",  title: "Chargeable is #{TransportOrder.payment_mode_display(chargeable.payment_mode)}"})
      elsif (has_privilege?(:edit_lr_charges) || can_edit_charges_for_prepaid_or_to_pay(chargeable)) && chargeable.edit_charge?
          link_to chargeable.transport_order_reference , multi_edit_charges_path(chargeable_params(chargeable))
      elsif permitted_to?(:view, :charges) || can_view_charges_for_prepaid_or_to_pay(chargeable)
        link_to chargeable.transport_order_reference , multi_show_charges_path(chargeable_params(chargeable))
      end
    }.safe_join_for_html(' ').presence
  end

  def link_to_invoice(transport_order, company_id, check_permission=false)
    if transport_order.invoice_id.present?
      if [transport_order.shipper_id, transport_order.service_provider_id].include?(company_id)
        type = transport_order.invoice_type(company_id)
        if check_permission.blank? || current_user.has_privilege?("view_#{type}_invoices")
          link_to transport_order.invoice_id, invoice_path(transport_order.invoice_id, type: type)
        else
          transport_order.invoice_id
        end
      else
        transport_order.invoice_id
      end
    end
  end

  def image_tag_for_receipt_or_delivery(consignment)
    return "" unless consignment.can_be_delivered?
    if consignment.receipt?(current_user)
      image_tag("record_receipt.png", :alt => "Record Receipt", :title => "Record Receipt", :class => 'tipsy_tag')
    else
      image_tag("record_delivery.png", :alt => "Record Delivery", :title => "Record Delivery", :class => 'tipsy_tag')
    end
  end

  def inventory_reference_str(lr_content)
    return "" if lr_content.blank?
    lr_content.inventory_reference.present? ? " (#{lr_content.inventory_reference})" : lr_content.delivery_order_number.present? ? "(DO - #{lr_content.delivery_order_number})" : ""
  end

  def show_pick_or_pickup_action(consignment)
    if permitted_to?(:record_pick, :consignments)
      if consignment.record_pickup? && consignment.require_location_level_pick?
        link_to image_tag("record_pickup.png", :alt => "Record Pick", :title => "Record Pick", :class => 'tipsy_tag'), record_pick_details_consignment_path(consignment)
      elsif @consignment.record_pickup?
        link_to image_tag("record_pickup.png", :alt => "Record Pickup", :title =>"Record Pickup", :class => 'tipsy_tag'), record_pickup_consignment_path(consignment)
      end
    end
  end

  def show_unpick_action(consignment)
    if permitted_to?(:record_pick, :consignments)
      if consignment.unpickable?
        link_to(image_tag("unpick.png", :alt => "Unpick", :title => "Unpick", :class => 'tipsy_tag'), unpick_consignment_path(consignment), :confirm => "All pick detail updates will be lost. Do you want to continue?") +
        h("\n") + link_to(image_tag('picklist.png', :alt => 'Print Picklist', :title => 'Print Picklist', :class => 'tipsy_tag'), print_picklist_consignment_path(@consignment), 'data-popup' => true)
      end
    end
  end

  def show_delivery_actions(consignment, action)
    if permitted_to?(:record_delivery, :consignments)
      if consignment.is_self_pickup_or_delivery? && consignment.invoice_number.blank?
         image_tag("record_delivery.png", :alt => "Record Delivery", :title => 'Invoice# is Blank', :class => 'tipsy_tag')
      elsif consignment.can_be_delivered?
         link_to(image_tag_for_receipt_or_delivery(consignment), record_delivery_consignment_path(consignment))
      end
    end
  end

  def show_edit_delivered_consignment(consignment)
    if permitted_to?(:record_delivery, :consignments) && consignment.parent_lr_id.blank?
      if delivered_and_pod_not_recieved(consignment)
         link_to image_tag('refresh.png', :alt => 'edc', :title => 'Edit Delivered Details', :class => 'tipsy_tag'), edit_delivered_consignment_consignment_path(consignment)
      end
    end
  end

  def delivered_and_pod_not_recieved(cons)
    cons.delivered? && !cons.pod_received?
  end

  def show_eta_link(consignment, action)
    if permitted_to?(:record_delivery, :consignments) && permitted_to?(:edit_eta, :consignments)
      facebox_link_to(image_tag('eta.png', :alt => 'Edit ETA', :title => 'Edit ETA', :class => 'tipsy_tag'), :url => edit_eta_consignment_path(consignment, :tab => action), :method => :get)
    end
  end

  def consignment_show_record_barcode(consignment)
    if permitted_to?(:manage_labels, :consignments)
      link_to image_tag('barcode_scan.png', :alt => 'Barcode', :title => 'See Package Labels', :class => 'tipsy_tag'), get_package_items_consignment_path(consignment)
    end
  end

  def consignment_show_record_weight(consignment)
    if consignment.edit_charge?
      if consignment.yet_to_dispatch? && permitted_to?(:record_weight, :consignments) && (consignment.outsourced_from_lr_id.blank? && consignment.parent_lr_id.blank?)
        link_to image_tag('weighing_scale.png', :alt => 'Record Weight', :title => 'Record Weight', :class => 'tipsy_tag'), record_weights_path(:transport_order_id => consignment.id)
      elsif !consignment.canceled? && permitted_to?(:record_weight, :consignments) && permitted_to?(:edit_after_dispatch, :consignments) && (consignment.outsourced_from_lr_id.blank? && consignment.parent_lr_id.blank?)
        link_to image_tag('weighing_scale.png', :alt => 'Record Weight', :title => 'Record Weight', :class => 'tipsy_tag'), record_weights_path(:transport_order_id => consignment.id)
      elsif current_user.has_privilege?(:trouble_shooter_privilege) && (consignment.outsourced_from_lr_id.blank? && consignment.parent_lr_id.blank?)
        link_to image_tag('weighing_scale.png', :alt => 'Record Weight', :title => 'Record Weight', :class => 'tipsy_tag'), record_weights_path(:transport_order_id => consignment.id)
      end
    end
  end

  def consignment_show_revision_weight(consignment,type="Weight",type_id=1)
      facebox_link_to(image_tag('revision.png', alt: "Revision Weight", title: "Revision Weight", class: "tipsy_tag"), url: view_weight_revision_path(:type => type, :type_id => type_id, :chargeable_id => consignment.id, :chargeable_type => consignment.class.base_class.name),
                      method: :get)
  end  

  def consignment_show_revision_charge(consignment,type="Weight",type_id=1)
    unless  [Invoice::SUBMITTED, Invoice::CLOSED].include?(consignment.try(:invoice).try(:status)) || consignment.canceled? || !consignment.automatic_charge_computation_required?
       facebox_link_to(image_tag('revision.png', alt: "Revision Charge", title: "Revision Charge", class: "tipsy_tag"), url: view_charge_revision_path(:type => type, :type_id => type_id, :chargeable_id => consignment.id, :chargeable_type => consignment.class.base_class.name),
                      method: :get)
    end
  end

  def show_additional_charge_icon(consignment)
    if consignment&.recompute_charges?
      facebox_link_to(image_tag('plus_small.png', alt: "Additional Charge", title: "Additional Charge", class: "tipsy_tag"), url: additional_charge_charges_path(:chargeable_id => consignment.id, :chargeable_type => consignment.class.base_class.name),
                      method: :get)
    end
  end

  def generate_package_labels_icon(consignment=nil)
    if permitted_to?(:generate_package_labels, :consignments)
      link_to image_tag('package_labels.png', :alt => 'Generate Package Labels', :title => 'Generate Package Labels', :class => 'tipsy_tag'), generate_package_labels_path(consignment.present? ? {:consignment_number => consignment.number} : { })
    end
  end

  def generate_package_labels_directly(consignment=nil, select_print_layout = false)
    if permitted_to?(:generate_package_labels, :consignments) && consignment.confirmed? && !consignment.canceled?
      if consignment.display_package_items.blank? || consignment.display_package_items.size == consignment.number_of_package_labels || consignment.display_package_items.size == consignment.display_lr_contents.sum(&:no_of_packages)
       if select_print_layout && consignment&.package_label_print_formats.present?
        facebox_link_to(image_tag('package_labels.png', :alt => 'Generate Package Labels', :title => 'Generate Package Labels', :class => 'tipsy_tag'), url: get_package_label_print_layout_consignment_path(consignment, generate_pkg: true), method: :get)
       else
        link_to image_tag('package_labels.png', :alt => 'Generate Package Labels', :title => 'Generate Package Labels', :class => 'tipsy_tag'), print_labels_consignment_path(consignment),  :target => "_blank"
       end
      else
        image_tag('package_labels.png', :alt => 'Generate Package Labels', :title => 'All the Package Labels not created', :class => 'tipsy_tag')
      end
    end
  end

  def labels_print_list(consignment=nil)
    arr = []
    arr << {"print_labels" => "Package Labels"}
    arr << {"print_master_package_labels" => "Master Package Labels"} if consignment.master_lr.package_items.select{|p| p.master_package_label.present?}.count > 0
    arr
  end

  def consignment_show_cancel(consignment)
    if permitted_to?(:cancel, :consignments)
      if consignment.cancelable?
        facebox_link_to image_tag("cross.png", :alt => "Cancel", :title => "Cancel consignment", :class => "tipsy_tag"), :url => cancel_form_consignment_path(consignment, :use_remote_form => 'false'), :method => :get
      end
    end
  end

  def consignment_show_close(consignment)
    if permitted_to?(:close, :consignments) && consignment.can_close_consignment?
      facebox_link_to image_tag('create_lr.png', :alt => 'CloseConsignment', :title => 'Close Consignment', :class => 'tipsy_tag'), :url => close_form_consignment_path(consignment, :use_remote_form => 'false'), :method => :get
    end
  end

  def consignment_show_request_rto(consignment)
    if consignment.can_request_rto?
      facebox_link_to image_tag('return.png', :alt => 'Request RTO', :title => 'Request RTO', :class => 'tipsy_tag'), url: request_rto_form_consignment_path(consignment), :method => :get
    end
  end

  def consignment_show_split(consignment)
    if permitted_to?(:split, :consignments) && consignment.can_split_consignment?
      if consignment.display_package_items.present? && consignment.display_package_items.size != consignment.number_of_package_labels
        image_tag('cut.png', :alt => 'Split Consignment', :title => 'All the Package Labels not created', :class => 'tipsy_tag')
      elsif consignment.active_manifest_lrs.present? && consignment.active_manifest_lrs_loaded.present? && !consignment.display_package_items.present?
        image_tag('cut.png', :alt => 'Split Consignment', :title => 'All the Package Labels not created', :class => 'tipsy_tag')
      else
        link_to image_tag('cut.png', :alt => 'Split Consignment', :title => 'Split Consignment', :class => 'tipsy_tag'), split_form_consignment_path(consignment)
      end   
    end
  end

  def consignment_show_consolidate(consignment)
    if consignment.split? && consignment.child_lrs.present? && current_user.has_privilege?('can_consolidate_split_lrs') 
       link_to image_tag('consolidate.png', :alt => 'Consolidate Split Lrs', :title => 'Consolidate Split Lrs', :class => 'tipsy_tag'), consolidate_split_lr_form_consignment_path(consignment)
    end
  end 

  def consignment_show_draft_consolidate(consignment)
    if consignment.draft? && current_user.has_privilege?('can_consolidate_draft_lrs') 
       link_to image_tag('consolidate.png', :alt => 'Consolidate Draft Lrs', :title => 'Consolidate Draft Lrs', :class => 'tipsy_tag'), consolidate_draft_lr_form_consignment_path(consignment)
    end
  end 

  def add_pick_detail_link(form, pick_table_id)
    form.fields_for :lr_pick_details, form.object.lr_pick_details.new, :child_index => 'NEW_RECORD' do |pf|
      link_to_function '+ add', "$('##{pick_table_id}').append('#{escape_javascript(render(partial: '/consignments/added_pick_detail', locals: { pf: pf }))}');"
    end
  end

  def can_edit_consignment?(consignment)
    # current_user && service_provider_view? && !consignment.canceled? && !consignment.delivered?
    current_user && service_provider_view? && !consignment.canceled? && !consignment.pod_for_invoicing_received?
  end

  def can_show_feedback_details?(consignment)
    consignment.try(:delivery_feedback_required?)
  end

  def can_enter_delivery_feedback(consignment)
    return false if consignment.outsourced_from_lr.present? || consignment.try(:delivery_feedback_recorded?)
    (consignment.delivered_at + 30.days) >=  DateTime.current && has_privilege?(:can_enter_delivery_feedback)
  end

  def can_assign_service_lane?(consignment)
    current_user && service_provider_view? && !consignment.canceled? && !consignment.lost? && !consignment.unclaimed?
  end

  def can_edit_consignment_deponds_dispatch?(consignment)
    can_edit_consignment?(consignment) && !consignment.dispatched?
  end

  def can_edit_invoice_number?(consignment)
    permitted_to?(:edit_after_dispatch, :consignments)
  end

  def outsourced_lr_present?(consignment)
    consignment.outsourced_lr.present? || consignment.procurement_request.try(:is_booked?)
  end

  def can_edit_consignment_with_permmission?(consignment, check_permission_for_before_dispatch=false)
    #!consignment.delivered? && (!consignment.dispatched? || permitted_to?(:edit_after_dispatch, :consignments)) && can_edit_consignment?(consignment)
    !consignment.delivered? && (consignment.dispatched? ? permitted_to?(:edit_after_dispatch, :consignments) : check_permission_for_before_dispatch.blank? || permitted_to?(:edit_consignment_before_dispatch, :consignments)) && can_edit_consignment?(consignment)
  end

  def can_edit_shipper_with_permmission?(consignment, check_permission_for_before_dispatch=false)
    return false if consignment.closed? && !consignment.delivered?
    consignment.delivered? ?
      current_user.has_privilege?(:edit_consignment_after_delivery) && can_edit_consignment?(consignment) :
      can_edit_consignment_with_permmission?(consignment, check_permission_for_before_dispatch)
  end

  def can_edit_consignment_service_with_permission(consignment)
    return false if consignment.closed? && !consignment.delivered?
    flag = consignment.delivered? ? current_user.has_privilege?(:edit_consignment_after_delivery) : true
    flag && (current_user.has_privilege?(:can_edit_service_on_consignments) || current_user.has_privilege?(:can_edit_special_service_on_consignments))
  end

  def check_for_pending_charge_updates?(consignment)
    consignment.is_cost_plus_model
  end

  def list_for_pending_charge_updates(consignment)
    Array.new.tap do |_list|
      _list << ["Select", nil]
      _list << ["Yes", false]  ## odd mapping since screen label is charge entry complete and db is pending
      _list << ["No", true]
    end
  end

  def options_for_facilities_selector(facilities, selected_facility=nil,auto_select=false)
    options = facilities.compact.map { |f| [f.full_name_with_code, f.id] }
    if auto_select
        options_for_select(options.unshift(["", nil]), selected_facility)
    else
       if options.size == 1
        options_for_select(options, options.first[1])
      else
        options_for_select(options.unshift(["", nil]), selected_facility)
      end
    end
    
  end

  def hold_status_icon(consignment)
    on_hold = consignment.consignment_holds.map { |h| [h.hold_type, h.remarks].reject(&:blank?).join(" => ")}.join("<br/>")
    if on_hold.present?
      image_tag('lock-orange.png', alt: 'On Hold', title: "#{on_hold}", class: 'tipsy_tag_html')
    end
  end

  def hold_link(consignment)
    facebox_link_to(image_tag('lock-blue.png', alt: "Put on Hold", title: "Put on Hold", class: "tipsy_tag"),
                    url: edit_hold_status_consignment_path(consignment),
                    method: :get)
  end

  def record_location_link(consignment)
    facebox_link_to(image_tag('force.png', alt: "Record Location", title: "Record Location", class: "tipsy_tag"),
                    url: record_location_consignment_path(consignment),
                    method: :get)
  end

  def permits_list(consignor_state, consignee_state)
    permits = []
    if consignor_state.blank? || consignee_state.blank? || consignor_state.eql?("Select State") || consignee_state.eql?("Select State")
      permits << "Permits depend on exit and entry states"
    elsif consignor_state != consignee_state
      exit_forms = Documentation.state_and_direction(consignor_state, Documentation::OUT)
      entry_forms = Documentation.state_and_direction(consignee_state, Documentation::IN)
      permits << "For exiting #{consignor_state}: #{exit_forms.map { |d| d.form_numbers }.join(', ')}" if exit_forms.present?
      permits << "For entering #{consignee_state}: #{entry_forms.map { |d| d.form_numbers }.join(', ')}" if entry_forms.present?
    end
    permits.present? ? permits.join('. ') : "None"
  end

  def display_service_provider_name(consignment)
    str = "#{consignment.service_provider.try(:name)} / #{facility_contact(consignment.serving_facility_at_origin)}"
    if consignment.outsourced?
      str = "#{str} (BA: #{consignment.procurement_service_provider_name})"
    end
    str
  end

  def service_provider_name_for_track(consignment)
    str = "#{consignment.service_provider.try(:name)}"
    if consignment.outsourced?
      str = "#{str} via #{consignment.procurement_service_provider_name}"
    end
    str
  end

  def consignment_content_summary(lr_content)
    return "# " if lr_content.blank?
    "# #{lr_content.product_name}#{inventory_reference_str(lr_content)}: #{lr_content.units} #{lr_content.unit_type&.downcase}"
  end

  def print_lr_link(consignment)
    if permitted_to?(:generate_lr_print, :consignments) && consignment.confirmed? && !consignment.canceled? && consignment.extn_can_print
      lr_errors = consignment.first_step_lr_errors
      tooltip = lr_errors.present? ? lr_errors.join(', ') : "Print"
      link_to_if lr_errors.blank?, image_tag('printer.png', :alt => 'Print', :title => tooltip, :class => 'tipsy_tag', :id => 'lr_print'), print_consignment_path(consignment), 'data-popup' => true, :target => "_blank"
    end
  end

  def ugc_notice_print_link(consignment)
    if consignment.consignment_holds.present? && consignment.consignment_holds.any? { |ch| ch.hold_type == ConsignmentHold::UGC_HOLD }
      link_to image_tag("resolve.png", size: "22x22", :alt => "UGC Hold Notice", :title => "UGC Hold Notice", :class => 'tipsy_tag'), ugc_notice_print_consignment_path(consignment), 'data-popup' => true, :target => "_blank"
    end
  end

  def email_lr_link(consignment)
    if current_user.has_privilege?('email_lr') && consignment.confirmed? && !consignment.canceled?
      lr_errors = consignment.first_step_lr_errors
      if lr_errors.present?
        image_tag('message.png', :alt => 'Email', :title => lr_errors.join(', '), :class => 'tipsy_tag', :id => 'lr_email')
      else 
        facebox_link_to image_tag("message.png", :alt => 'Email', :title => 'Email Lr', :class => 'tipsy_tag', :id => 'lr_email'), :url => email_form_consignment_path(@consignment), :method => :get
        end
     end
  end

  def print_product_invoice_link(lr)
    attachment = lr.first_product_invoice_attachment
    if attachment.present?
      link_to image_tag('printer.png', :alt => 'Print', :title => "Product Invoice Print", :class => 'tipsy_tag hidden', :id => 'lr_product_invoice_print'), attachment.document.url, 'data-popup' => true, :target => "_blank"
    end
  end

  def create_consignment_view_name(form_type)
    case form_type.presence
    when "turbo"
      "Create Consignment"
    when "record_turbo"
      "Create Consignment (manual)"
    when "record_internal"
      "Record Internal Consignment"
    when "turbo_outsourced"
      "Create Outsourced Consignment"
    when "turbo_outsourced_manual"
      "Create Outsourced Consignment (manual)"
    else
      "Create Consignment"
    end
  end

  def hide_consignment_number?(form_type)
    form_type.present? && ["turbo", "turbo_outsourced", "turbo_outsourced_manual"].include?(form_type)
  end

  def internal?(form_type)
    form_type.present? && form_type == "record_internal"
  end

  def outsourced?(form_type)
    form_type.present? && ["turbo_outsourced", "turbo_outsourced_manual"].include?(form_type)
  end

  def record_present_in_consignment_invoice_table?(consignment)
    consignment.consignment_invoice.present?
  end

  def display_star_if_special_services(document)
    " ( #{document.special_services.map(&:name).join(', ')} ) " if document.special_services.try(:compact).present?
  end

  def show_rto(consignment)
    if permitted_to?(:record_delivery, :consignments) && consignment.can_return_consignment? && consignment.state != Lr::RTO && consignment.state == Lr::REQUEST_RTO
      link_to(image_tag('record_receipt.png', :alt => 'RTO', :title => 'RTO', :class => 'tipsy_tag'), record_return_consignment_path(consignment))
    end
  end

end
