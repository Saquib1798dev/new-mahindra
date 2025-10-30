module GenerateMenuHelper

  def generate_menu
    return [] if current_user.blank?
    cache_key = "User-#{current_user.id}-#{Digest::MD5.hexdigest(current_user.user_privilege_symbols.to_s)}"
    User.cache_fetch(expires_in=2.hours, cache_key) do
    #if session[:menu].blank?
    menu = []
      if current_user.is_tt?
        menu << ["Home" , messages_path]
      else
        menu << ["Home" , dashboard_path]
        menu << ["Tasks" , tasks_summary_task_dashboards_path] if has_privilege?(:view_tasks)
        menu << ["RFP" , rfp_headers_path] if has_privilege?(:view_initiated_rfps) || has_privilege?(:view_received_rfps)
        if shipper?
          if has_privilege?(:view_initiated_quotes) || has_privilege?(:view_received_quotes)
            menu << ["Requests", quotes_path]
          elsif has_privilege?(:view_pickup_requests)
            menu << ["Requests", bookings_quotes_path]
          elsif has_privilege?(:view_consignments)
            menu << ["Consignments", consignments_path]
          end
          menu << ["Invoices", invoices_path(:type => VENDOR)] if has_privilege?(:view_vendor_invoices)
          menu << ["Inventory", inventories_path] if has_privilege?(:view_inventory)
          menu << ["Service Orders", service_orders_path(:company_id => current_company.id)] if has_privilege?(:manage_supplementary_service_orders) || has_privilege?(:view_supplementary_service_orders)
        elsif service_provider?
          if has_privilege?(:view_initiated_quotes)
            menu << ["Requests", initiated_quotes_quotes_path]
          elsif has_privilege?(:view_received_quotes)
            menu << ["Requests", quotes_path]
          end
          menu << bookings_tab_privilege_path if bookings_tab_privilege_path.present?
          menu << ["Deliveries", deliveries_consignments_path] if has_privilege?(:view_consignments)
          menu << ["Service Orders", service_orders_path(:company_id => current_company.id)] if has_privilege?(:manage_supplementary_service_orders) || has_privilege?(:view_supplementary_service_orders)
          menu << custom_vechile_sub_menu("Vehicles/Drivers", vehicle_availabilities_path) if check_vehicle_permission
          if has_privilege?(:view_customer_invoices) || has_privilege?(:view_vendor_invoices) || has_privilege?(:view_mediated_invoices) || has_privilege?(:can_edit_customer_invoice) || has_privilege?(:can_edit_vendor_invoice)
            if has_privilege?(:view_customer_invoices) || has_privilege?(:can_edit_customer_invoice)
              menu << ["Invoices", invoices_path(:type => CUSTOMER)]
            elsif has_privilege?(:view_vendor_invoices) || has_privilege?(:can_edit_vendor_invoice)
              menu << ["Invoices", invoices_path(:type => VENDOR)]
            end
          end
          menu << ["Inventory", inventories_path] if has_privilege?(:view_inventory)
        end
        menu << ["Reports", reports_path] if check_reports_permission
        menu << ["ControlTower", ct_dashboard_path] if has_privilege?(:ct_operator) || has_privilege?(:ct_supervisor) || has_privilege?(:ct_head) ||
                has_privilege?(:ct_account_manager_v2) || has_privilege?(:ct_operator_v2) || has_privilege?(:ct_supervisor_v2) || has_privilege?(:ct_head_v2)
        #menu << generate_mobile_menu if check_mobile_permission
        menu << generate_analytics_menu if generate_analytics_menu[1].present?
        menu << generate_system_menu if generate_system_menu[1].present?
      end
      build_custom_menu(session[:user_token], menu) if has_privilege?(:can_view_custom_menu)
      menu << ["Execute", mobile2_dashboard_path] if has_privilege?(:can_view_mobile_functionality)
      menu << generate_sub_menu("Settings", profile_user_path(current_user))
      menu << ["Bulk Actions", cancel_lr_form_path]
      #session[:menu] = menu
    #end
    #session[:menu]
    menu
    end
  end

#  def show_analytics_menu
#    analytics_config = current_company.company_analytics_config
#    analytics_privilege_ids = CompanyPrivilege.where(:privilege_classification => "analytics").map(&:id)
#    analytics_custom_privilege_ids = @current_user.company.custom_privileges.where('name like "__custom_analytics%"').pluck(:id) 
#    current_user_analytics_subscribed_privileges = @current_user.subscribed_privileges.where(:privilege_id => analytics_privilege_ids, :privilege_type => :CompanyPrivilege).count > 0 || 
#                   @current_user.subscribed_privileges.where(:privilege_id => analytics_custom_privilege_ids, :privilege_type => :CustomPrivilege).count > 0 ||
#                   ( @current_user.privilege_group_id == 0 && @current_company.subscribed_company_privileges.where(:company_privilege_id => analytics_privilege_ids).count >0)
#    service_provider? && analytics_config.present? && analytics_config.analytics_enabled && current_user_analytics_subscribed_privileges
#  end

  def generate_system_menu
    return @system_sub_menu if @system_sub_menu.present?
    sub_menu = ["System", []]
    sub_menu[1].push(["Reprocessable API", reprocessable_api_requests_path]) if has_privilege?(:manage_reprocessable_api_requests)
    sub_menu
  end

  def generate_user_menu
    menu = []
    if session[:linked_users].present? && session[:linked_users].size != 1
      linked_users = session[:linked_users].map{|u| u if u.id != current_user.id}.compact.presence || current_user.linked_users
      if linked_users.present?
        sub_menu = [current_user.try(:name), [["Profile", profile_user_path(current_user)]]]
        linked_users.each do |user|
          sub_menu[1].push(["#{user.try(:name)} - #{user.try(:company_name)}", switch_session_session_path(id: user.id)])
        end
        menu << sub_menu
      else
        menu = [[current_user.try(:name), profile_user_path(current_user)]]
      end
    else
      menu = [[current_user.try(:name), profile_user_path(current_user)]]
    end
    return menu
  end

  def generate_analytics_menu
    return @analytics_sub_menu if @analytics_sub_menu.present?
    analytics_config = current_company.try(:company_analytics_config).presence 
    if analytics_config.blank? && current_company.present? && !current_company.shipx_customer?
      analytics_config = current_company.try(:first_shipx_customer_vendor).try(:company_analytics_config).presence || current_company.try(:shipx_customer).try(:company_analytics_config) 
    end
    sub_menu = ["Analytics", []]
    return sub_menu if  !analytics_config.present? || !analytics_config.analytics_enabled || !analytics_config&.config_json.present?
    views = JSON.parse(analytics_config.config_json)["views"]
    sub_sub_menu = views.group_by{|view_name, view| view[CompanyAnalyticsConfig::VIEW_GROUP]}.map{|view_group, view_parent| [view_group.present? ?  view_group.titleize : "Others" , view_parent.map{|view_name, view| [view_name.titleize, analytics_show_view_path(:view => view_name)] if (!view['custom'] && has_privilege?("analytics_" + view_name)) || (view['custom'] && has_privilege?("__custom_analytics_" + view_name)) }.compact ] }
    sub_sub_menu.reject!{|k,v| v.blank?}
    sub_menu = ["Analytics", sub_sub_menu ]
    sub_menu[1].push(["Advance Analytics", analytics_redirect_path, 'new_tab']) if  service_provider? && has_privilege?("analytics_redirect")
    @analytics_sub_menu = sub_menu
  end

  def build_custom_menu(user_token, menu)
    custom_menu     = CUSTOM_MENU

    custom_menu && custom_menu.each do |key, sub_menu|
      custom_sub_menu_list = []
      sub_menu.each do |k, v|
        next unless v.is_a?(Hash)
        url_link = v["is_token_present"]==true ? v["link"]+"?token=#{user_token}" : v["link"]
        custom_sub_menu_list << [v["sub_menu_name"], url_link]
      end
      menu << [sub_menu["menu_name"], custom_sub_menu_list] if custom_sub_menu_list.flatten.compact.uniq.present?
    end
  end

  def check_vehicle_permission
    return has_privilege?(:manage_vehicles) ||has_privilege?(:manage_drivers) || 
           has_privilege?(:manage_vehicle_availabilities) || has_privilege?(:can_view_attached_vehicles)
  end

  def check_reports_permission
    status = false
    base_reports = shipper? ? SavedReport.shipper_base_reports : SavedReport.base_reports
    base_reports.each do |report|
      status = true if report[:permission].present? && permitted_to?(report[:permission], :reports)
      break if status
    end
    status || current_user.saved_reports.present? || current_user.accessible_shared_reports.present? || current_user.custom_reports.present?
  end

  def check_mobile_permission
    status =  permitted_to?(:record_pickup_on_handheld, :mobile_lrs) || permitted_to?(:record_delivery_on_handheld, :mobile_lrs) ||
           permitted_to?(:scan_delivery_on_handheld, :mobile_lrs) || permitted_to?(:record_pod_on_handheld, :mobile_lrs) ||
           permitted_to?(:scan_pod_on_handheld, :mobile_lrs) || permitted_to?(:putaway_inventory_on_handheld, :mobile_inventories)
           permitted_to?(:load_trailer_by_package_scan_on_handheld, :mobile_lrs) || permitted_to?(:unload_trailer_by_package_scan_on_handheld, :mobile_lrs) ||
           permitted_to?(:move_inventory_on_handheld, :mobile_inventories) || permitted_to?(:manage_trips_on_handheld, :mobile_manifests) ||
           permitted_to?(:loading_supervisor, :mobile_supervisor) || permitted_to?(:create_trips_on_handheld, :mobile_manifests) 
    status
  end

  def generate_mobile_menu
    #mobile menu moved here
    access_key = 0
    menu = ["Execute",[]]
    menu[1].push(['Record Pickup', mobile_record_pickup_lrs_path, access_key+= 1]) if permitted_to?(:record_pickup_on_handheld, :mobile_lrs)
    menu[1].push(['Record Delivery', mobile_record_delivery_lrs_path, access_key+=1]) if permitted_to?(:record_delivery_on_handheld, :mobile_lrs)
    menu[1].push(["Scan Delivery", "zxing://scan/?ret=#{ShipxConfig::CURRENT_HOST_NAME}/mobile/lrs/record_delivery/%7BCODE%7D",access_key+=1]) if permitted_to?(:scan_delivery_on_handheld, :mobile_lrs)
    menu[1].push(['Record POD', mobile_record_pod_lrs_path, access_key+= 1]) if permitted_to?(:record_pod_on_handheld, :mobile_lrs)
    menu[1].push(["Scan POD", "zxing://scan/?ret=#{ShipxConfig::CURRENT_HOST_NAME}/mobile/lrs/record_pod/%7BCODE%7D", access_key+= 1]) if permitted_to?(:scan_pod_on_handheld, :mobile_lrs)
    #menu[1].push(['Record Secondary', mobile_record_secondary_lrs_path, access_key+= 1]) if permitted_to?(:record_secondary_on_handheld, :mobile_lrs)
    #menu[1].push(['Load Trailer', mobile_load_trailer_lrs_path, access_key+= 1]) if permitted_to?(:load_trailer_on_handheld, :mobile_lrs)
    #menu[1].push(['Unload Trailer', mobile_unload_trailer_lrs_path, access_key+= 1]) if permitted_to?(:unload_trailer_on_handheld, :mobile_lrs)
    menu[1].push(["Load Trailer by Package Scan", mobile_load_trailer_by_package_scan_path, access_key+= 1]) if permitted_to?(:load_trailer_by_package_scan_on_handheld, :mobile_lrs)
    menu[1].push(["Unload Trailer by Package Scan", mobile_unload_trailer_by_package_scan_path, access_key+= 1]) if permitted_to?(:unload_trailer_by_package_scan_on_handheld, :mobile_lrs)
    menu[1].push(["Putaway From Dock", mobile_putaway_inventories_path, access_key+= 1]) if permitted_to?(:putaway_inventory_on_handheld, :mobile_inventories)
    #menu[1].push(["Putaway From Store Front", mobile_putaway_store_front_inventories_path, access_key+= 1]) if permitted_to?(:putaway_store_front_inventory_on_handheld, :mobile_inventories)
    menu[1].push(["Move Inventory", mobile_move_inventories_path, access_key+= 1]) if permitted_to?(:move_inventory_on_handheld, :mobile_inventories)
    menu[1].push(["Manage Trips", mobile_manage_trip_index_path, access_key+= 1]) if permitted_to?(:manage_trips_on_handheld, :mobile_manifests)
    menu[1].push(["Create Trips", mobile_trips_path, access_key+= 1]) if permitted_to?(:create_trips_on_handheld, :mobile_manifests)
    menu[1].push(["Manage Dispatches", loading_supervisor_path, access_key+= 1]) if permitted_to?(:loading_supervisor, :mobile_supervisor)
    if current_user.api_enabled?
      menu[1].push([lastmile_apk_image_tag,lastmile_apk_url]) if lastmile_apk_exists?
      menu[1].push(['Last Mile Delivery App', lastmile_apk_url]) if lastmile_apk_exists?
      menu[1].push(['Consignee Appointment App', caa_apk_url]) if caa_apk_exists?
    end
    menu = menu[1][0] if menu[1].length == 1
    menu
  end

  def custom_vechile_sub_menu(name,path)
    #widgets/_vehicle_tabnav.html.erb same logic using here
    sub_menu = [name,[]]
    if has_privilege?(:manage_vehicles) || has_privilege?(:manage_drivers) || has_privilege?(:manage_vehicle_availabilities) || has_privilege?(:can_view_attached_vehicles)
      sub_menu[1].push(['Available Vehicles', vehicle_availabilities_path]) if has_privilege?(:manage_vehicle_availabilities)
      sub_menu[1].push(['Attached Vehicles', attached_vehicles_path(type: 'leased')]) if has_privilege?(:can_view_attached_vehicles)
      sub_menu[1].push(['Provided Vehicles', attached_vehicles_path(type: 'provided')]) if has_privilege?(:can_view_attached_vehicles)
      sub_menu[1].push(['Subscribed Vehicles', vehicles_path]) if has_privilege?(:manage_vehicles)
      sub_menu[1].push(['Subscribed Drivers', subscribed_drivers_path]) if has_privilege?(:manage_drivers)
    else
      sub_menu = [name,path]
    end
    sub_menu = sub_menu[1][0] if sub_menu[1].is_a?(Array) && sub_menu[1].length == 1
    sub_menu
  end

  def generate_sub_menu(name,path)
    #layputs/_second_level_menu.html.erb same logic using here
    sub_menu = [name,[]]
    if current_user.is_tt?
      #admin setting menu
        sub_menu[1].push(['Staff', admin_staffs_path])
        sub_menu[1].push(['Transporters', admin_service_providers_path])
        sub_menu[1].push(['Shippers', admin_shippers_path])
        sub_menu[1].push(['Cities', home_admin_cities_path])
        sub_menu[1].push(['City Aliases', { :controller => '/admin/cities', :action => 'city_aliases' }])
        sub_menu[1].push(['Waypoints', mapping_admin_waypoints_path])
        sub_menu[1].push(['Pin', home_admin_pin_codes_path])
        sub_menu[1].push(['Services', admin_services_path])
        sub_menu[1].push(['Vehicles', list_admin_truck_categories_path])
        sub_menu[1].push(['Database', { :controller => '/admin/tasks', :action => 'database' }])
        sub_menu[1].push(['Misc', {:controller => '/admin/tasks', :action => 'misc'}])
        sub_menu[1].push(['Account', profile_user_path(current_user)])
        sub_menu[1].push(['Checklists', check_list_headers_path]) if has_privilege?(:can_manage_checklists)
        sub_menu[1].push(['Hold Type', admin_hold_types_path])
        #sub_menu[1].push(['Default Hold', show_default_hold_subscriptions_list_path(:tab => "admin")])
    elsif service_provider?
      #service provider menu
      if current_user.is_management?
        sub_menu[1].push(['Corporate', service_provider_path(current_user.employed_by.id)])
        sub_menu[1].push(['Branches', facilities_path])
        sub_menu[1].push(['Users', users_path])
        sub_menu[1].push(['Transportation Services', fetch_provided_services_service_provider_path(current_user.employed_by.id, :service_category_id => current_company.service_categories.first.id)])
        sub_menu[1].push(['Supplementary Services', manage_supplementary_services_path(:company_id => current_user.employed_by.id)]) if has_privilege?(:manage_supplementary_services)
        sub_menu[1].push(['States', serviced_states_service_provider_path(current_user.employed_by.id)])
        sub_menu[1].push(['Customers', partners_path(:partner => CUSTOMER, :type => PRIMARY)])
        sub_menu[1].push(['Vendors', partners_path(:partner => VENDOR)])
        sub_menu[1].push(['Hubs', partners_path(:partner => HUB_COMPANY)]) if current_company.shipx_customer? && has_privilege?(:manage_hubs)
        sub_menu[1].push(['Contracts', contracts_path(:type => CUSTOMER)])
        sub_menu[1].push(['Checklists', check_list_headers_path])
        if has_privilege?(:manage_payment_accounts)
          sub_menu[1].push(['Payment Accounts', payment_accounts_path]) # We want this to be always permissioned
        elsif has_privilege?(:manage_ledgers)
          sub_menu[1].push(['Payment Accounts', ledgers_path])
        end
        sub_menu[1].push(['Notifications', multi_edit_notification_subscriptions_path(:company_id => current_company.id, :role_type => EventNotificationSubscription::DEFAULT_ROLE, :company_role_type => EventNotificationSubscription::SERVICE_PROVIDER)])
      elsif !current_user.is_management?
        sub_menu[1].push(['Corporate', service_provider_path(current_user.employed_by.id)]) if has_privilege?(:manage_company)
        sub_menu[1].push(['Branches', facilities_path]) if has_privilege?(:manage_branches)
        sub_menu[1].push(['Customers', return_cutomsers_path]) if check_customers_permission || has_privilege?(:can_view_customers)
        sub_menu[1].push(['Hubs', partners_path(:partner => HUB_COMPANY)]) if current_company.shipx_customer? && has_privilege?(:manage_hubs)
        sub_menu[1].push(['Products', shipper_products_path(current_user.employed_by.id)]) if has_privilege?(:manage_products)
        sub_menu[1].push(['Users', users_path]) if has_privilege?(:manage_users)
        sub_menu[1].push(['Transportation Services', fetch_provided_services_service_provider_path(current_user.employed_by.id, :service_category_id => current_company.service_categories.first.id)]) if has_privilege?(:manage_transportation_services)
        sub_menu[1].push(['Vendors', partners_path(:partner => VENDOR)]) if has_privilege?(:manage_vendors) || has_privilege?(:can_view_vendors)
        sub_menu[1].push(['Transit Time',service_provider_lanes2_index_path(current_company, :lane_type => 'Service')]) if has_privilege?(:can_manage_lane)
        sub_menu[1].push(['Regions',service_provider_regions_path(current_company)]) if has_privilege?(:can_manage_lane)
        sub_menu[1].push(['Routes',service_provider_lanes2_index_path(current_company, :lane_type => 'Operation')]) if has_privilege?(:can_manage_lane)
        sub_menu[1].push(['Contracts', contracts_path(:type => has_privilege?(:view_customer_contract) ? CUSTOMER : VENDOR)]) if has_privilege?(:view_customer_contract) || has_privilege?(:view_vendor_contract) || has_privilege?(:edit_vendor_contract) || has_privilege?(:edit_customer_contract)
        if has_privilege?(:manage_payment_accounts)
          sub_menu[1].push(['Payment Accounts', payment_accounts_path]) # We want this to be always permissioned
        elsif has_privilege?(:manage_ledgers)
          sub_menu[1].push(['Payment Accounts', ledgers_path])
        end
      end
      sub_menu[1].push(['Account', profile_user_path(current_user)]) if sub_menu[1].present?
    elsif shipper?
      #shipper menu
      if current_user.is_management?
        sub_menu[1].push(['Corporate', shipper_path(current_user.employed_by.id)])
        sub_menu[1].push(['Branches', facilities_path])
        sub_menu[1].push(['Users', users_path])
        sub_menu[1].push(['Products', shipper_products_path(current_user.employed_by.id)])
        sub_menu[1].push(['Transportation Services', fetch_shipper_services_shipper_path(current_user.employed_by.id,:service_category_id => current_company.service_categories.first.id)])
        sub_menu[1].push(['Supplementary Services', manage_supplementary_services_path(:company_id => current_user.employed_by.id)]) if has_privilege?(:manage_supplementary_services)
        # sub_menu[1].push(['Trucks', subscribed_truck_categories_shipper_path(current_user.employed_by.id)])
        sub_menu[1].push(['Companies', partners_path(:partner => CUSTOMER)])
        sub_menu[1].push(['Transporters', partners_path(:partner => VENDOR)])
        sub_menu[1].push(['Hubs', partners_path(:partner => HUB_COMPANY)]) if current_company.shipx_customer? && has_privilege?(:manage_hubs)
        sub_menu[1].push(['Notifications', multi_edit_notification_subscriptions_path(:company_id => current_company.id, :role_type => EventNotificationSubscription::DEFAULT_ROLE, :company_role_type => EventNotificationSubscription::SERVICE_USER)])
        sub_menu[1].push(['Account', profile_user_path(current_user)])
      elsif !current_user.is_management?
        sub_menu[1].push(['Corporate', shipper_path(current_user.employed_by.id)]) if has_privilege?(:manage_company)
        sub_menu[1].push(['Branches', facilities_path]) if has_privilege?(:manage_branches)
        sub_menu[1].push(['Users', users_path]) if has_privilege?(:manage_users)
        sub_menu[1].push(['Transportation Services', fetch_shipper_services_shipper_path(current_user.employed_by.id,:service_category_id => current_company.service_categories.first.id)]) if has_privilege?(:manage_transportation_services)
        sub_menu[1].push(['Products', shipper_products_path(current_user.employed_by.id)]) if has_privilege?(:manage_products)
        sub_menu[1].push(['Companies', partners_path(:partner => CUSTOMER)]) if check_customers_permission
        sub_menu[1].push(['Transporters', partners_path(:partner => VENDOR)]) if has_privilege?(:manage_vendors)
        sub_menu[1].push(['Hubs', partners_path(:partner => HUB_COMPANY)]) if current_company.shipx_customer? && has_privilege?(:manage_hubs)
      end
    end
    if sub_menu[1].blank?
      sub_menu = [name,path]
    elsif sub_menu[1].length == 1
      sub_menu = sub_menu[1][0]
    end
    sub_menu
  end

  def check_customers_permission
    return has_privilege?(:manage_primary_customers) || has_privilege?(:manage_secondary_customers) || has_privilege?(:manage_primary_customer_facilities) || has_privilege?(:can_access_facility_dashboard)
  end

  def check_customer_vendor_privilege(partner, type, entity = nil)
    if partner == CUSTOMER 
      privilege = case type
                  when "primary" then entity.present? ? has_privilege?(:manage_primary_customer_facilities) : has_privilege?(:manage_primary_customers)
                  when "secondary" then has_privilege?(:manage_secondary_customers)
                  end
    else
      privilege = has_privilege?(:manage_vendors)
    end
    privilege
  end

  def return_cutomsers_path
    path = profile_user_path(current_user)
    if has_privilege?(:manage_primary_customers)
      path = partners_path(:partner => CUSTOMER, :type => PRIMARY)
    elsif has_privilege?(:manage_secondary_customers)
      path = partners_path(:partner => CUSTOMER, :type => SECONDARY)
    elsif has_privilege?(:manage_primary_customer_facilities)
      path = partners_path(:partner => CUSTOMER, :type => PRIMARY, entity: FACILITY)
    elsif has_privilege?(:can_view_customers)
      path = partners_path(:partner => CUSTOMER, :type => PRIMARY)
    elsif current_company.shipx_customer? && (has_privilege?(:can_access_facility_dashboard))
      path = dashboard_facilities_path
    end
    path
  end

  def generate_button_dropdown_menu(title=nil,menu_array=[])
    return "" unless menu_array.present?

    menu = "<div class='dropdown dropdown-mouseover'>
            <button class='btn btn-primary dropdown-toggle btn-xs' type='button' data-toggle='dropdown'>#{title}</button>
            <ul class='dropdown-menu'>"
    menu_array.each do |arr|
      str = (arr[2].present? ? " data-confirm='Delete this #{arr[3]}?' data-method=#{arr[2]}" : "")
      if arr[0].blank?
        menu += "<li>#{arr[1]}</li>"
      else
        menu += "<li><a href="+arr[1]+"#{str}>"+arr[0]+"</a></li>"
      end
    end
    menu += "</ul></div>"
    menu.html_safe  #Safe
  end

  def generate_list_actions(type,facility)
    menu_item = []
    case type
    when "facility"
     menu_item.push(["Edit",edit_facility_path(facility)])
     menu_item.push(["Delete",facility_path(facility),"delete","facility"]) if !facility.is_primary
     menu_item.push(["Schedule",schedules_path(:facility_id => facility.id)])
     menu_item.push(['LR Ranges', lr_ranges_path(:facility_id => facility.id)])
     menu_item.push(['Warehouse', locations_path(:facility_id => facility.id)]) if facility.track_inventory_by_location?
     menu_item.push(['Monthly Targets', monthly_targets_path(:facility_id => facility.id)])
     menu_item.push(['Calendars', edit_calendar_facility_path(facility)]) if true || @facility.is_ship_from_address
     menu_item.push(['Trip Number Range', manifest_ranges_path(:facility_id => facility.id)])
     menu_item.push(['Seal Number Range', seal_ranges_path(:facility_id => facility.id)])
     menu_item.push(['Custom Range', custom_ranges_path(:facility_id => facility.id)])
     menu_item.push(['Distance', distances_path(:facility_id => facility.id)])
     menu_item.push(['Checklists', checklists_path(:facility_id => facility.id)])
     menu_item.push(['', common_unlock_link(facility,HoldType::ENTITY_TYPE['Branch/Facilities'],false)]) if common_unlock_link(facility,HoldType::ENTITY_TYPE['Branch/Facilities']).present?
     menu_item.push(['', common_hold_link(facility,HoldType::ENTITY_TYPE['Branch/Facilities'],false) ]) if common_hold_link(facility,HoldType::ENTITY_TYPE['Branch/Facilities']).present?
    end
    generate_button_dropdown_menu("Actions",menu_item)
  end

  def bookings_tab_privilege_path
    if has_privilege?(:view_pickup_requests)
      return ["Bookings", dashboard_quotes_path]
    elsif has_privilege?(:view_consignments)
      return ["Bookings", consignments_path]
    elsif has_privilege?(:view_planner)
      return ["Bookings", planner_service_provider_lanes2_index_path(current_company)]
    elsif has_privilege?(:manage_manifests)
      return ["Bookings", manifests_path]
    elsif has_privilege?(:view_service_provider_challan)
      return ["Bookings", list_challans_manifests_path]
    elsif has_privilege?(:manage_procurements) || has_privilege?(:view_challan_tab)
      return ["Bookings", challans_manifests_path]
    elsif has_privilege?(:can_manage_market_vehicle_approval) || has_privilege?(:can_approve_market_vehicle)
      return ["Bookings", market_vehicle_auths_path]
    end
  end
end
