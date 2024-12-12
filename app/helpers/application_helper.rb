# Methods added to this helper will be available to all templates in the application.
module ApplicationHelper
  
  def vehicle_availability_status_icon(vehicle_availability)
    if [VehicleAvailability::AVAILABLE, VehicleAvailability::GATE_CHECK_IN_ALLOWED].include?(vehicle_availability.status)
      image_tag("green.png", :alt => 'available', :title => 'Available', :class => 'tipsy_tag')
    elsif [VehicleAvailability::NOT_READY, VehicleAvailability::APPROVED].include?(vehicle_availability.status)
      image_tag("yellow.png", :alt => 'not-ready', :title => 'Not Ready', :class => 'tipsy_tag')
    elsif vehicle_availability.status == VehicleAvailability::EXPIRED
      image_tag("red.png", :alt => 'expired', :title => 'Expired', :class => 'tipsy_tag')
    end
  end

  def attached_vehicle_status_icon(vehicle, provider_id, receiver_id)
    av = vehicle.active_attached_vehicle_for(provider_id, receiver_id)
    if av.present?
      image_tag("truck_attached16.png", alt: 'attached', title: "Attached Vehicle: #{av.first.current_run_status}", class: 'tipsy_tag')
    else
      image_tag("truck_small.png", alt: 'nonattached', title: "Non Attached Vehicle", class: 'tipsy_tag', :style => "display:none")
    end
  end

  def attached_vehicle_available_free_kms(vehicle, provider_id, receiver_id)
    av = vehicle.try(:active_attached_vehicle_for, provider_id, receiver_id)
    if av.present?
      free_kms_left = av.first.current_free_kms_remaining
      if free_kms_left > 0
        "(#{'%.2f' % free_kms_left} KMs left)"
      end
    end
  end

  def current_company_is_mediator_or_broker
    @mediator_or_broker ||= current_company.is_mediator || current_company.is_broker
  end

  def print_update_address_alert_message_if_required
    if @corporate_office.address_line1.blank? && @corporate_office.address_line2.blank?
      if shipper?
       link = link_to "Please update your address.", edit_shipper_path(@shipper)
      else
       link = link_to "Please update your address.", edit_service_provider_path(@service_provider)
      end
       "<p class=\"alert\">#{link}</p>".html_safe #Safe
    end
  end

  def page_title
    @page_title || current_company.presence.try(:page_title) || Company.page_title
  end

  def fav_icon
    current_company.presence.try(:fav_icon) || Company.fav_icon
  end

  def my_h(value)
   value.present? ? h(value) : safe_space
  end

  def no_precision(float_value)
    float_value.present? ? float_value.round : 0
  end

  def two_digit_precision(float_value, apply_for_blank=false, apply_for_negative=false)
    return 0 unless apply_for_blank || (float_value.present? && float_value > 0) || apply_for_negative
    number_with_precision(float_value.to_f, :precision => 2)
  end

  def highlight_menu(menu)
    if menu == @selected_menu
      "class='selected active'".html_safe #Safe
    end
  end

  def show_search_note_if_required(records, page_size=DEFAULT_SEARCH_PAGE_SIZE)
    if records.present? && records.size >= page_size
      "<p class='grey_box'>Showing top #{page_size} records. There may be more records, please refine your search criteria.</p>".html_safe #Safe
    end
  end

  def transport_order_reference_with_link(document)
    if document.present?
      if document.is_a?(AttachedVehicleOrder)
        vehicle_type = document.attached_vehicle_id.blank? ? 'Daily vehicle' : @invoice_type.eql?("customer") ? "Provided vehicle" : "Leased vehicle"
        facebox_link_to("#{vehicle_type} #{document.try(:display_name)}",
                        alt: "LR/VHC carried on #{vehicle_type}",
                        title: "LR/VHC carried on #{vehicle_type}",
                        class: 'tipsy_tag',
                        method: :get,
                        url: carried_transport_orders_attached_vehicle_order_path(document))
      elsif document.is_a?(TripOrder)
        link_to_if document.manifest.try(:number).present?, document.manifest.try(:number), :controller => 'manifests', :action => 'show', :id => document.manifest.try(:id) 
      else
        path = case
               when document.is_a?(Lr)
                 consignment_path(document) 
               when document.is_a?(SuppServiceOrderBill)
                 service_order_path(document.supplementary_service_order) if document.supplementary_service_order.present?
               when document.is_a?(Manifest)
                manifest_path(document)
               when document.is_a?(Invoice)
                invoice_path(document)
               else
                 procurement_challan_path(document.response, document)
               end
        link_to document.transport_order_reference, path
      end
    end
  end

  def reconcilable_number(document)
    if document.present?
        number = case
               when document.is_a?(Lr)
                 document.number
               when document.is_a?(SuppServiceOrderBill)
                 document.supplementary_service_order.try(:number)
                when document.is_a?(TripOrder)
                   document.manifest.try(:number)
               else
                 ''
               end
        number
    end
  end

  def class_name_constant(object)
    object.class.name.upcase
  end

  def pincode(facility_or_city)
    if class_name_constant(facility_or_city) == 'FACILITY'
      a = facility_or_city
      "#{a.address_line3} [#{a.pin}]"
    else
      ""
    end
  end

  def shipx_gmap_url
    "http://maps.googleapis.com/maps/api/js?key=#{shipx_gmap_key}&amp;hl=&amp;sensor=false".html_safe #Safe
  end

  def shipx_gmap_key
    Ym4r::GmPlugin::ApiKey.get(:host => request.host)
  end

  def highlight_nav_link(menu)
    if menu == @selected_nav_link
      "class=active"
    end
  end

  def highlight_solutions_nav(menu)
    if menu == @solutions_nav
      "active"
    end
  end

  def highlight_notification_nav(menu)
    if menu == @company_role_type
      "active"
    end
  end

  def safe_space
    '&nbsp;'.html_safe #Safe
  end

  def safe_empty_string
    "".html_safe #Safe
  end

  def safe_br
    "<br />".html_safe #Safe
  end

  def safe_back_image
    '&laquo; back'.html_safe #Safe
  end

  def safe_laquo
    '&laquo;'.html_safe #Safe
  end

  def safe_raquo
    '&raquo;'.html_safe #Safe
  end

  def safe_degree_c
    "&deg;C".html_safe #Safe
  end

  def mobile_go_back_link(default_path)
    link_to(image_tag('back.png', :alt => safe_back_image, :title => "go back", :class => 'tipsy_tag'), (default_path.present? ? default_path : :back))
  end


  def go_back_link
    #if request.referer.present?
     # "<span class='highlight'>"+link_to("&laquo; back", request.referer)+"</span>"
     #link_to(image_tag('back.png', :alt => '&laquo; back', :title => 'go back', :class => 'tipsy_tag'), request.referer)
    #end
     link_to(image_tag('back.png', :alt => safe_back_image, :title => 'go back', :class => 'tipsy_tag'), :back)
  end

  def go_back_or_to_default(default_path, default_title_text='go_back')
    if request.referer.present? && request.referer != request.url
     #link_to(image_tag('back.png', :alt => '&laquo; back', :title => 'go back', :class => 'tipsy_tag'), request.referer)
     link_to(image_tag('back.png', :alt => safe_back_image, :title => 'go back', :class => 'tipsy_tag'), :back)
    else
     link_to(image_tag('back.png', :alt => safe_back_image, :title => default_title_text, :class => 'tipsy_tag'), default_path)
    end
  end

  def go_back_or_default_link(default_path)
    request.referer.present? && request.referer != request.url ? request.referer : default_path
  end

  def formatted_date(date=Time.current, with_time=false)
    if date.present?
      if date.is_a?(String)
        date
      else
        date = date.in_time_zone if date.is_a?(DateTime) || date.is_a?(Time)
        if with_time
          date.strftime('%d-%b-%Y %I:%M %p')
        else
          date.strftime('%d-%b-%Y')
        end
      end
    end
  end

  # this is possibly not getting used as controller formatted_date2 may be getting used.
  def formatted_date2(date=Time.current, with_time=false)
    if date.present?
      if date.is_a?(String)
        date
      else
        date = date.in_time_zone(Time.zone) if date.is_a?(DateTime) && Time.zone.present?
        with_time ? date.strftime('%d-%b-%Y %I:%M %p') : date.strftime('%d-%b-%Y')
      end
    end
  end

  def color_if_odd(i)
    return 'class="stripe"' if i % 2 == 1
  end

  def cycle_odd_and_even_class(i)
    i % 2 == 0 ? "even" : "odd"
  end

  def random_bg
    bg = %w(red_bg orange_bg green_bg blue_bg) # CSS classes defined in tt.css
    bg[rand(bg.size)]
  end

  def highlight_as_search_result
    if defined? @search_result and @search_result
      "widget_search"
    else
      ""
    end
  end

  def link_to_return_to_consignments_from_search
    if defined? @search_result and @search_result
      link_to 'Return to Active consignments', consignments_path
    end
  end

  def link_to_return_to_invoices_from_search
    if defined? @search_result and @search_result
      link_to 'Return to Active invoices', invoices_path
    end
  end

  # percentage - a number between 0 and 100 
  # color_code - one of 'green', 'red' or 'yellow'
  def render_status_bar(percentage, color_code)
    # background-position should be between -120 (0% full) to -60 (100% full)
    position = 60 * percentage/100 - 120
    image = case color_code
      when "red"
        '/images/status_bar/percentImage_back4.png'
      when "yellow"
        '/images/status_bar/percentImage_back2.png'
      when "green" 
        '/images/status_bar/percentImage_back1.png'
    end
    style="margin: 0pt; padding: 0pt; width: 60px; height: 12px; background-position: #{position}px 50%; background-image: url(\'#{image}\');"

    "<img style=\"#{style}\" alt=\"#{percentage}%\" src=\"/images/status_bar/percentImage60.png\" title=\"#{percentage}%\"/>".html_safe #Safe
  end

  def bool_to_img(bool)
    if bool
      #image_tag('tick.png')
      image_tag('check.png')
    else
      #image_tag('cross.png')
      image_tag('cross.png')
    end
  end

  def bool_to_yes_no(bool)
    bool == true ? 'Yes' : 'No'
  end

  def check_if_true(bool)
    image_tag('check.png') if bool
  end

  def tick_if_true(bool)
    image_tag('tick.png') if bool
  end

  def message_alert
    new_msg_count = current_user.received_messages.unopened
    if new_msg_count > 0
      image_tag('email.png') + 
      " <span style='vertical-align:super;'>(<strong>#{new_msg_count}</strong> new #{new_msg_count > 1 ? 'messages' : 'message'})</span>".html_safe #Safe
    else
      image_tag('email_open.png') + 
      ' <span style="vertical-align:super;">(No new messages)</span>'.html_safe #Safe
    end    
  end

  def print_if_not_blank(str)
    if !str.blank?
      safe_empty_string + str + safe_br
    end
  end

  def rating_points(sp_response)
    rating(sp_response).try(:star)
  end

  def rating(sp_response)
    sp_response.service_provider.rating
  end

  def service_provider(sp_response)
    sp_response.service_provider
  end

  def shipment_summary(quote)
    quote.summary if quote.present?
  end

  def consignment_summary(consignment)
    consignment.try(:summary).to_s if consignment.present?
  end

  def facility_contact(facility, delim="/ ")
    facility.try(:contact_details, delim)
  end

  def contact_details(sp_response, delim="/ ", show_corp=true)
    facility, is_primary_facility = contact_facility(sp_response)
    str = safe_empty_string
    str += ( is_primary_facility && show_corp ? "<b>(<abbr title='Corporate Office'>C</abbr>)</b> ".html_safe : "") #Safe
    contact = facility_contact(facility, delim)
    str = str + contact if contact.present?
    str
  end

  def contact_facility(sp_response)
    f = sp_response.serving_facility # our new of new code
    if f.present?
      return f.is_primary ? [f, true] : [f, false]
    end

    # TODO REMOVE following; not required; present just for for backward
    # compatibility
=begin
    service_provider = sp_response.service_provider
    quote = sp_response.quote
    origin = quote.origin_city
    destination = quote.destination_city
    contact_facility = service_provider.facilities.find_by_city(origin) ||
                       service_provider.facilities.find_by_city(destination) ||
                       service_provider.primary_facility
    # if contact_facility has no user attached - instead return primary
    # facility.
    contact_facility.users.empty? ? service_provider.primary_facility : contact_facility

    # return true if it is the corporate office
    contact_facility == service_provider.primary_facility ? [contact_facility, true] : [contact_facility, false]
=end
  end

  def mode_icon(quote)
    image_tag('i/Icon-Truck.png', :alt => "Road Shipment")
  end

  def rfq_status(quote, is_admin_view=false)
    count = 0
    responses = quote.valid_responses
    responses.each do |sp_response|
      if sp_response.responded?
        count = count + 1
      end
    end
    # is_admin_view ? "#{count}/#{quote.quote_service_provider_responses.size} replies" : pluralize(count, "reply")
    "#{count}/#{responses.size} replies"
  end

  def shipper_contact_details(quote, delim="<br/><br/>")
    if !quote.requester
      return ""
    else
      str = "<strong>".html_safe + "#{quote.requester.name}" + "</strong>".html_safe #Safe
      user = quote.consignee_company_id == quote.requester_id ? quote.consignee_user : quote.consignor_user
      if user
        arr = [user.name, user.mobile_number, user.email].select { |e| e.present? }
        str = str + "#{delim}<strong>Contact: </strong>".html_safe + arr.join("/ ") #Safe
      end
      return str
    end
  end

  def company_contact_details(quote, company_type = :shipper, delim="<br/>")
    if company_type == :shipper
      shipper_contact_details(quote, delim)
    else
      if company_type == Lr::CONSIGNOR
        company  = quote.consignor_company_name
        facility = quote.origin_facility

        user_name   = quote.display_consignor_name
        user_mobile = quote.display_consignor_phone
        user_email  = quote.display_consignor_email   
      elsif company_type == Lr::CONSIGNEE
        company  = quote.consignee_company_name
        facility = quote.destination_facility

        user_name   = quote.display_consignee_name
        user_mobile = quote.display_consignee_phone
        user_email  = quote.display_consignee_email   
      end
      if company.blank?
        ""
      else
        str = "<strong>".html_safe + "#{company}" + "</strong>".html_safe #Safe
        if facility.present? && facility.name.present?
          str = str + ", " + facility.try(:name)
        end
        arr = [user_name.try(:wrap, 25), user_mobile, user_email.try(:wrap, 25)].select { |e| e.present? }
        str = str + "#{delim}<strong>Contact: </strong>".html_safe + arr.join("/ ") #Safe
        str
      end
    end
  end

  def routing_information(response)
    str = ""
    if response.routing_information.present? && response.number_of_stops.present?
      "#{response.routing_information}; #{response.number_of_stops} stops"
    elsif response.routing_information.present?
      response.routing_information
    elsif response.number_of_stops.present?
      "#{response.number_of_stops} stops"
    else
      "N/A"
    end
  end

  def transit_time(response)
    if response.transit_time.present?
      response.transit_time
    else
      safe_space
    end
  end

  def booking_link_for_lrs
    if current_user.is_tt?
      bookings_admin_quotes_path
    else
      bookings_quotes_path
    end
  end

  def checkbox_checked_attribute(boolean_flag)
    boolean_flag == true ? 'checked' : ''
  end

  def link_to_with_remote_and_spinner(title, options)
    element_id    = options.delete(:id)    || options[:html].delete(:id)    || ('link_to_' + title.underscore.tr(' ', '_'))
    element_class = options.delete(:class) || options[:html].delete(:class) || ('link_to_' + title.underscore.tr(' ', '_'))
    container_id  = options.delete(:container_id) || element_id

    out = safe_empty_string
    unless spinner = options.delete(:spinner)
      spinner = "#{element_id}_spinner"
      out << image_tag('spinner.gif', :id => spinner, :style => 'display:none').html_safe #Safe
    end
    options[:remote] = true
    options[:id] = element_id
    options[:class] = element_class
    url = options.delete(:url)
    out << link_to(title, url ,options).html_safe #Safe
    out
  end

  def remote_form_with_spinner_tag(url, options={}, &block)
    #options[:complete] = "$('#redbox_spinner').hide(); "
    #options[:loading]  = "$('#redbox_spinner').show(); "
    options[:remote] = true
    form_tag(url, options, &block)
  end

  def remote_form_with_spinner_for(object, options={}, &block)
     #options[:complete] = "$('#redbox_spinner').hide(); "
     #options[:loading]  = "$('#redbox_spinner').show(); "
     options[:remote] = true
     form_for(object, options, &block)
  end

  def remote_or_normal_form_for(object, options, &block)
    if options[:use_remote_form] == true
      options.merge(:remote => true)
      form_for(object, options, &block)
    else
      form_for(object, options, &block)
    end
  end

  def show_vendor_or_customer_tabnav(is_partner, is_sp)
    if is_partner
      if is_sp
        show_vendor_tabnav_if_required(is_partner)
      elsif @partner.present? && @partner.is_a?(HubCompany)
        tabnav :hub_company
      elsif !is_sp
       show_customer_tabnav_if_required(is_partner)
      end
    end
  end

  def stringify_list(options)
    options.map { |elem| [elem.first, elem.last && elem.last.to_s] }
  end

  def load_customer_specific_css(company, user=nil, alternate_company=nil)
    if user.presence.try(:primary_facility).try(:theme).present?
      stylesheet_link_tag "/theme/#{user.primary_facility.theme}.css", :media => "screen, projection"
    elsif company.presence.try(:theme).present?
      stylesheet_link_tag "/theme/#{company.theme}.css", :media => "screen, projection"
    elsif alternate_company.presence.try(:theme).present?
      stylesheet_link_tag "/theme/#{alternate_company.theme}.css", :media => "screen, projection"
    elsif company.presence.try(:shipx_customer).try(:theme).present?
      stylesheet_link_tag "/theme/#{company.shipx_customer.theme}.css", :media => "screen, projection"
    end
  end

  def load_default_theme_css
    stylesheet_link_tag "/theme/#{Rails.application.config.shipx_default_theme}.css", :media => "screen, projection" if Rails.application.config.shipx_default_theme.present?
  end

  def load_customer_specific_js(company, user=nil, alternate_company=nil)
    if user.presence.try(:primary_facility).try(:theme).present?
      javascript_include_tag "/theme/#{user.primary_facility.theme}.js"
    elsif company.presence.try(:theme).present?
      javascript_include_tag "/theme/#{company.theme}.js"
    elsif alternate_company.presence.try(:theme).present?
      javascript_include_tag "/theme/#{alternate_company.theme}.js"
    elsif company.presence.try(:shipx_customer).try(:theme).present?
      javascript_include_tag "/theme/#{company.shipx_customer.theme}.js"
    end
  end

  def load_default_theme_js
    javascript_include_tag "/theme/#{Rails.application.config.shipx_default_theme}.js" if Rails.application.config.shipx_default_theme.present?
  end

  def prefix_with_ltlt(string)
    "&laquo; ".html_safe + "#{string}" #Safe
  end

  def url_for_logging_in
    session_path
  end

  def url_for_change_password(user)
    change_password_user_url(user)
  end

  def reset_time
    @t0 = Time.current
  end

  def log_time(str)
    reset_time if @t0.nil?
    current = Time.current
    Rails.logger.info("perf: #{str} #{current} [#{(current - @t0).round(3)}]")
  end

  def log_time_taken(str)
    start_time = Time.current
    yield if block_given?
    end_time = Time.current
    if (end_time - start_time > 1.0e-5)
      Rails.logger.debug("#{str} : @ " + end_time.to_s + ", Time Taken(" + (end_time - start_time).to_s + ")")
    else 
      Rails.logger.debug("#{str} : @ " + end_time.to_s)
    end
  end
  def ajax_loader_image
    safe_empty_string.tap do |strout|
      strout << image_tag('ajax-loader.gif', :alt => 'Loading please wait', :title => 'Loading please wait', :class => 'tipsy_tag loading_img',:style=>'display:none;')
    end
  end
  def flush
    Rails.logger.flush
  end

  def apk_folder
    File.join Rails.root, 'public', 'apks'
  end

  def apk_url
    "/apks/"
  end

  def theme_folder(company)
    File.join Rails.root, 'public', 'theme', "#{company.theme}"  if company.presence.try(:theme).present?
  end

  def default_theme_folder
    File.join Rails.root, 'public', 'theme', "#{Rails.application.config.shipx_default_theme}" if Rails.application.config.shipx_default_theme.present?
  end

  def theme_url(company)
    "/theme/#{company.theme}" if company.presence.try(:theme).present?
  end

  def default_theme_url
    "/theme/#{Rails.application.config.shipx_default_theme}" if Rails.application.config.shipx_default_theme.present?
  end

  def current_git_branch
    `git log -n 1 --format=format:'%d%C(reset)'`.split[1].match(/^(.*?)[,\)]/)[1] rescue ''
  end

  def display_units(unit)
    du = Hash.new
    du = {'Absolute' => 'Per Trip', 'Per Ton Km' => 'PTPK'}
    return du[unit].present? ? du[unit] : unit
  end

  def set_task_setting_action(path,diff_path=nil)
    diff_path = path if diff_path.blank?
    return (params[:type] == TASK ? (diff_path+"?type=#{TASK}") : path)
  end

  def set_tabnav_task_or_default_setting
    return (params[:type] == TASK ? :corporate : :ct)
  end

  def fetch_parent_class_name(common)
    case common.class.name
    when "Shipper" then common.class.name.classify.constantize.superclass.name
    else common.class.name
    end
  end

  def common_revision_link(common,entity_type=nil)
    entityable_type = fetch_parent_class_name(common)
    entity_type ||= entityable_type
    hold = common.holds.joins(:hold_type => :task_types)
    if hold.present? 
      tasks = Ct::Task.check_tasks(hold.map(&:hold_type_id),entityable_type,common.id)
      facebox_link_to(image_tag('revision.png', alt: "Request for revision", title: "Request for revision", class: "tipsy_tag small_image"),
                      url: request_revision_path(:parent_type => entityable_type,:type => entity_type,:id=>common.id),
                      method: :get) if tasks.length != hold.length
    end
  end

  def common_hold_link(common,entity_type=nil,with_icon=true)
    entityable_type = fetch_parent_class_name(common)
    entity_type ||= entityable_type
    hold = common.holds
    hold_type = HoldType.fetch_entity(entity_type)
    icon = with_icon ? image_tag('lock-blue.png', alt: "Put On Hold", title: "Put On Hold", class: "tipsy_tag ") : "Put On Hold"
    facebox_link_to(icon,
                    url: edit_hold_status_common_path(:parent_type => entityable_type,:type => entity_type,:id=>common.id,:unlock=>false),
                    method: :get) if (hold_type.length !=0 && (hold.length ==0 || hold.length != hold_type.length))
  end

  def common_unlock_link(common,entity_type=nil,with_icon=true)
    entityable_type = fetch_parent_class_name(common)
    entity_type ||= entityable_type
    hold = common.holds
    icon = with_icon ? image_tag('unlock-blue.png', alt: "Remove From Hold", title: "Remove From Hold", class: "tipsy_tag ") : "Remove From Hold"
    facebox_link_to(icon,
                    url: edit_hold_status_common_path(:parent_type => entityable_type,:type => entity_type,:id=>common.id,:unlock=>true),
                    method: :get) unless hold.blank?
  end

  def common_hold_status_icon(common)
    on_hold = common.holds.map { |h| [hold_type_for(h), h.remarks].reject(&:blank?).join(" => ")}.join("<br/>")
    image_tag('lock-orange.png', alt: 'On Hold', title: "#{on_hold}", class: 'tipsy_tag_html') if on_hold.present?
  end

  def hold_type_for(hold)
    hold.is_a?(Hold) ? hold.hold_type&.hold_type : hold.hold_type
  end

  def extension_point_list
    EXTENSION_POINTS.map{|a| [a.titleize, a]}
  end

  def currency_symbol(user=nil)
    user = user.presence || current_user
    if user.try(:country_code_from_facility).blank? || (user.country_code_from_facility == "IN")
      "rupee.png"
    else
      "dollar.png"
    end
  end

  def currency_code(user=nil)
    user = user.presence || current_user
    user.try(:currency_code).to_s
  end

  def additional_ref_display_value(data)
    return "" if data["value"].blank?
    case data["ref_type"]
      when AdditionalRefConfig::SUPPORTED_TYPE_SELECT then data["value"]
      when AdditionalRefConfig::SUPPORTED_TYPE_DATE then formatted_date(Time.parse(data["value"]), data["value"].size > 11)
      when AdditionalRefConfig::SUPPORTED_TYPE_NUMERIC then data["value"]
      else data["value"]
    end
  end


  #method for link to function  the code is working fine without this so lets check on dev or uat how this works
  #this method is used in views
  # def link_to_function(name = nil, options = {}, html_options = {}, &block)
  #   if options.is_a?(String) || options.is_a?(Symbol)
  #     # Handle the case where options is a string or symbol, typically the function name
  #     js_function = options
  #     html_options[:href] = '#'
  #   else
  #     # Handle the case where options is a hash and contains the JavaScript function
  #     js_function = options.delete(:onclick) || ''
  #   end

  #   html_options[:onclick] = "#{js_function}; return false;"
  #   html_options[:href] = '#' unless html_options.key?(:href)

  #   # Generate the link manually using content_tag
  #   content_tag(:a, name, html_options, &block)
  # end

end

#unnecessary
# hack for facebox_link_to
# module FaceboxRenderHelper
#   alias :orig_facebox_link_to :facebox_link_to
#   def facebox_link_to(name, options = {}, html_options = {})
#     html_options = options[:html] if html_options.blank? && options[:html].present?
#     orig_facebox_link_to(name, options, html_options)
#   end
# end
