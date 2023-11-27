# Possible company_privileges
# shipper_create_quote
# shipper_view_bookings
# shipper_create_pickup_request
# shipper_reassign_transporter
# shipper_cancel_pickup_request
# shipper_create_customers
# shipper_create_branches
# shipper_create_users
# shipper_create_vendors
# shipper_print_consignment
# shipper_record_pickup
# shipper_record_delivery
# shipper_record_events
# shipper_modify_settings
# shipper_create_and_view_reports
# shipper_misc
#
# service_provider_view_consignment
# service_provider_record_events
# service_provider_record_delivery
# service_provider_record_response
# service_provider_create_pickup_request
# service_provider_create_consignment
# service_provider_record_pickup
# service_provider_record_intransit_updates
# service_provider_manage_manifest
# service_provider_manage_procurement
# service_provider_print_consignment
# service_provider_modify_settings
# service_provider_create_and_view_reports
# service_provider_accept_pickup_request
# service_provider_misc



authorization  do
  role :guest do
    has_permission_on :quotes, :to => :track_shipment
    has_permission_on :authorization_rules, :to => :read
    has_permission_on :authorization_usages, :to => :read
  end

  # only for development
  role :Shipper_user do
    includes :guest
  end
  role :ServiceProvider_user do
    includes :guest
    has_permission_on :consignments, :to => :read
  end


  # right now admin is same as user so, not adding any role for him..
  role :shipper_user_misc do
    title "this contains other misc actions which comes by default for a shipper"
    includes :guest
    has_permission_on :quotes, :to => :track_shipment
  end

  # Add for auto_complete method
  role :shipper_user_create_quote do
    has_permission_on :quotes, :to=> :create do
      if_attribute :shipper_id => is {user.company_id}
    end
    has_permission_on :responses, :to=> [:read, :book] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_view_bookings do
    has_permission_on :quotes, :to => :read do
      if_attribute :customer_ids => contains {user.company_id}
    end
    has_permission_on :consignments, :to => :read do
      if_attribute :customer_ids => contains {user.company_id}
    end
    has_permission_on :quotes,  :to => :search do
      if_permitted_to :read, :quote
    end
    has_permission_on :consignments,  :to => :search do
      if_permitted_to :read, :consignment
    end
  end

  role :shipper_user_create_pickup_request do
    has_permission_on :quotes, :to=> :create_pickup_request do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_reassign_transporter do
    has_permission_on :quotes, :to => :service_provider_reassignment do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

=begin
  role :shipper_user_cancel_pickup_request do
    has_permission_on :quotes, :to => [:cancel] do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :shipper_user_create_customers do
    has_permission_on 'partners/partners', :to => [:create]
    has_permission_on 'partners/partners', :to => [:read, :update] do
      # if_attribute :customer_ids => contains {user.company_id}
      # OR
      if_attribute :vendor_ids => contains {user.company_id}
    end
    has_permission_on ['partners/facilities', 'partners/users', 'partners/subscribed_users'], :to => [:manage] do
      if_permitted_to :update, :company
    end
  end
  role :shipper_user_create_vendors do
    has_permission_on 'partners/partners', :to => [:create]
    has_permission_on 'partners/partners', :to => [:read, :update] do
      if_attribute :customer_ids => contains {user.company_id}
    end
    has_permission_on ['partners/facilities', 'partners/users', 'partners/subscribed_users'], :to => [:manage] do
      if_permitted_to :update, :company
    end
  end
=end

  role :shipper_admin_create_branches do
    has_permission_on :facilities, :to => :manage_and_destroy do
      if_attribute :company_id => is {user.company_id}
    end
  end

  role :shipper_admin_create_users do
    has_permission_on :users, :to => :manage_and_destroy do
      if_attribute :company_id => is {user.company_id}
      # Add more checks here..
    end
  end

  role :shipper_user_create_consignment_from_request do
    has_permission_on :lrs, :to => :create do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_print_consignment do
    has_permission_on :consignments, :to => :print do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_record_pick do
    has_permission_on :consignments, :to => [:record_pick, :record_weight] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_record_delivery do
    has_permission_on :consignments, :to => [:record_delivery, :record_weight] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_cancel_consignment do
    has_permission_on :consignments, :to => [:cancel] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_edit_consignment_after_dispatch do
    has_permission_on :consignments, :to => [:edit_after_dispatch] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_can_split_draft_consignment do
    has_permission_on :consignments, :to => [:can_split_draft_consignment] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_record_events do
    has_permission_on :consignments, :to => :record_event do
      if_attribute :customer_ids => contains {user.company_id}
    end

    has_permission_on :events, :to => [:create, :read] do
      if_attribute :eventable_customer_ids => contains {user.company_id}
    end
  end

  role :shipper_admin_modify_settings do
    has_permission_on :shippers, :to => [:show, :update] do
      if_attribute :id => is {user.company_id}
    end
    has_permission_on :products, :to => :manage_and_destroy do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :shipper_admin_create_and_view_reports do
    has_permission_on :reports, :to => :shipper_reports
  end 

  role :shipper_user_manage_procurements do
    has_permission_on :shipper_procurements, :to => :manage
  end

  role :shipper_user_close_consignment do
    has_permission_on :consignments, :to => [:close] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_split_consignment do
    has_permission_on :consignments, :to => [:split] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_generate_package_labels do
    has_permission_on :consignments, :to => [:generate_package_labels] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_generate_lr_print do
    has_permission_on :consignments, :to => [:generate_lr_print] do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_can_view_browser_functionality do
    has_permission_on :mobile2_lrs, :to => :can_view_browser_functionality do
    if_attribute :customer_ids => contains {user.company_id}
    end
  end

  #===============================================================#
  # right now admin is same as user so, not adding any role for him..
  role :service_provider_user_misc do
    title "this contains other misc actions which comes by default for a shipper"
    includes :guest
    has_permission_on :quotes, :to => :track_shipment
    #has_permission_on :lrs, :to => :create
  end

  role :service_provider_user_view_consignments do
    has_permission_on :consignments, :to => :read do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_events do
    has_permission_on :consignments, :to => :record_event do
      if_attribute :service_provider_id => is {user.company_id}
    end

    has_permission_on :events, :to => [:create, :read] do
      if_attribute :eventable_service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_pick do
    has_permission_on :consignments, :to => [:record_pick, :record_weight] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_delivery do
    has_permission_on :consignments, :to => [:record_delivery, :record_weight] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_cancel_consignment do
    has_permission_on :consignments, :to => [:cancel] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_consignment_after_dispatch do
    has_permission_on :consignments, :to => [:edit_after_dispatch] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_split_draft_consignment do
    has_permission_on :consignments, :to => [:can_split_draft_consignment] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end


  role :service_provider_user_record_response do
    has_permission_on :responses, :to => [:show, :update, :create, :compare] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_hold do
    has_permission_on :consignments, :to => [:edit_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_add_customer_hold do
    has_permission_on :holds, :to => [:add_customer_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_remove_customer_hold do
    has_permission_on :holds, :to => [:remove_customer_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_add_vendor_hold do
    has_permission_on :holds, :to => [:add_vendor_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_remove_vendor_hold do
    has_permission_on :holds, :to => [:remove_vendor_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_revision_consignment do
    has_permission_on :revision, :to => [:revision_consignment] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_revision_consignment_charge do
    has_permission_on :revision, :to => [:revision_consignment_charge] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_group_task do
    has_permission_on :tasks, :to => [:view_group_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_task_types_groups do
    has_permission_on :ct_settings_task_types, :to => [:manage_and_delete]
    has_permission_on :ct_settings_groups, :to => [:manage_and_delete]
  end

  role :service_provider_user_view_tasks do
    has_permission_on :ct_settings_task_types, :to => [:manage_and_delete]
    has_permission_on :ct_settings_groups, :to => [:manage_and_delete]
    has_permission_on :tasks, :to => [:view_tasks] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_create_task do
    has_permission_on :tasks, :to => [:create_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_cancel_task do
    has_permission_on :tasks, :to => [:cancel_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_start_task do
    has_permission_on :tasks, :to => [:start_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_assign_task do
    has_permission_on :tasks, :to => [:assign_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_execute_task do
    has_permission_on :tasks, :to => [:execute_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_add_contract_hold do
    has_permission_on :holds, :to => [:add_contract_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_remove_contract_hold do
    has_permission_on :holds, :to => [:remove_contract_hold] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_group_task do
    has_permission_on :tasks, :to => [:view_group_task] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_generate_package_labels do
    has_permission_on :consignments, :to => [:generate_package_labels] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_generate_lr_print do
    has_permission_on :consignments, :to => [:generate_lr_print] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_labels do
    has_permission_on :consignments, :to => [:manage_labels] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_create_pickup_request do
    has_permission_on :pickup_requests, :to => :create do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  # role :service_provider_user_create_consignment do
  #   has_permission_on :consignments, :to => :create_consignment
  #   has_permission_on :consignments, :to => :create
  # end

  # role :service_provider_user_book_consignment do
  #   has_permission_on :consignments, :to => :book_consignment
  #   has_permission_on :consignments, :to => :create
  # end

  role :service_provider_user_book_turbo_consignment do
    has_permission_on :consignments, :to => :book_turbo_consignment
    has_permission_on :consignments, :to => :create
  end

  role :service_provider_user_record_turbo_consignment do
    has_permission_on :consignments, :to => :record_turbo_consignment
    has_permission_on :consignments, :to => :create
  end

  role :service_provider_user_record_internal_consignment do
    has_permission_on :consignments, :to => :record_internal_consignment
    has_permission_on :consignments, :to => :create
  end

  role :service_provider_user_book_turbo_outsourced_consignment do
    has_permission_on :consignments, :to => :book_turbo_outsourced_consignment
    has_permission_on :consignments, :to => :create
  end

  role :service_provider_user_book_turbo_outsourced_manual_consignment do
    has_permission_on :consignments, :to => :book_turbo_outsourced_manual_consignment
    has_permission_on :consignments, :to => :create
  end

  role :service_provider_user_create_consignment_from_request do
    has_permission_on :lrs, :to => :create 
  end

  role :service_provider_user_create_consignment_from_challan do
    has_permission_on :lrs, :to => :create 
  end

  role :service_provider_user_manage_manifest do
    has_permission_on :manifests, :to => :create
    has_permission_on :manifests, :to => [:read, :update] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_procurements do
    has_permission_on :procurements, :to => :create
    has_permission_on :procurements, :to => [:read, :update] do
      if_attribute :requester_id => is {user.company_id}
    end
    has_permission_on :challans, :to => :manage do
      if_attribute :shipper_id => is {user.company_id}
    end
    has_permission_on :manifests, :to => :challan # add more error checks here..
  end

  role :service_provider_user_accept_pickup_request do
    has_permission_on :lrs, :to => :manage do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_print_consignment do
    has_permission_on :consignments, :to => :print do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_loading_supervisor do
    has_permission_on :lrs, :to => :create
    has_permission_on :mobile_supervisor, :to => :loading_supervisor do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_pickup_on_handheld do
    has_permission_on :mobile_lrs, :to => :record_pickup_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_delivery_on_handheld do
    has_permission_on :mobile_lrs,:mobile2_lrs, :to => :record_delivery_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_scan_delivery_on_handheld do
    has_permission_on :mobile_lrs, :to => :scan_delivery_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_pod_on_handheld do
    has_permission_on :mobile_lrs, :to => :record_pod_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_scan_pod_on_handheld do
    has_permission_on :mobile_lrs, :to => :scan_pod_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_pod_for_mobile2 do
    has_permission_on :mobile2_lrs, :to => :record_pod_for_mobile2 do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_scan_pod_for_mobile2 do
    has_permission_on :mobile2_lrs, :to => :scan_pod_for_mobile2 do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_scan_pod_by_lr_entry_for_mobile2 do
    has_permission_on :mobile2_lrs, :to => :scan_pod_by_lr_entry_for_mobile2 do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  # role :service_provider_user_record_secondary_on_handheld do
  #   has_permission_on :mobile_lrs, :to => :record_secondary_on_handheld do
  #     if_attribute :service_provider_id => is {user.company_id}
  #   end
  # end

  # role :service_provider_user_load_trailer_on_handheld do
  #   has_permission_on :mobile_lrs, :to => :load_trailer_on_handheld do
  #     if_attribute :service_provider_id => is {user.company_id}
  #   end
  # end

  # role :service_provider_user_unload_trailer_on_handheld do
  #   has_permission_on :mobile_lrs, :to => :unload_trailer_on_handheld do
  #     if_attribute :service_provider_id => is {user.company_id}
  #   end
  # end

  role :service_provider_user_load_trailer_by_package_scan_on_handheld do
    has_permission_on :mobile_lrs, :to => :load_trailer_by_package_scan_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_unload_trailer_by_package_scan_on_handheld do
    has_permission_on :mobile_lrs, :to => :unload_trailer_by_package_scan_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_add_load_trailer_by_package_scan_on_handheld do
    has_permission_on :mobile_lrs, :to => :add_load_trailer_by_package_scan_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_add_unload_trailer_by_package_scan_on_handheld do
    has_permission_on :mobile_lrs, :to => :add_unload_trailer_by_package_scan_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_create_lr_and_dispatch_trip do
    has_permission_on :mobile_lrs, :to => :can_create_lr_and_dispatch_trip do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_move_inventory_on_handheld do
    has_permission_on :mobile_inventories, :to => :move_inventory_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_putaway_inventory_on_handheld do
    has_permission_on :mobile_inventories, :to => :putaway_inventory_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  # role :service_provider_user_putaway_store_front_inventory_on_handheld do
  #   has_permission_on :mobile_inventories, :to => :putaway_store_front_inventory_on_handheld do
  #     if_attribute :service_provider_id => is {user.company_id}
  #   end
  # end

  role :service_provider_user_record_delivery_on_handheld do
    has_permission_on :mobile2_lrs, :to => :record_delivery_on_handheld do
    if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_consignment_record_location_for_mobile2 do
    has_permission_on :mobile2_lrs, :to => :consignment_record_location_for_mobile2 do
    if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_package_labels do
    has_permission_on :mobile2_lrs, :to => :manage_package_labels do
    if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_view_browser_functionality do
    has_permission_on :mobile2_lrs, :to => :can_view_browser_functionality do
    if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_other_documents_upload_for_mobile2 do
    has_permission_on :mobile2_lrs, :to => :other_documents_upload_for_mobile2 do
    if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_inspect_vehicle_on_handheld do
    has_permission_on :mobile2_inspect_vehicles, :to => :inspect_vehicle_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_trip_on_handheld do
    has_permission_on :mobile_manifests, :to => :manage_trips_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_create_trip_on_handheld do
    has_permission_on :mobile_manifests, :mobile2_manifests, :to => :create_trips_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_event_manifest_on_mobile do
    has_permission_on :mobile_manifests, :mobile2_manifests, :to => :record_event_manifest_on_mobile do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_record_event_lr_on_mobile do
    has_permission_on :mobile_manifests, :mobile2_manifests, :to => :record_event_lr_on_mobile do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_trip_on_handheld do
    has_permission_on :mobile_manifests, :mobile2_manifests, :to => :manage_trips_on_handheld do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_shipment_and_delivery_detail_report do
    has_permission_on :reports, :to => :shipment_and_delivery_detail_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_delivery_summary_report do
    has_permission_on :reports, :to => :delivery_summary_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_shipment_summary_report do
    has_permission_on :reports, :to => :shipment_summary_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_secondary_lr_or_challan_report do
    has_permission_on :reports, :to => :secondary_lr_or_challan_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_procurement_efficiency_report do
    has_permission_on :reports, :to => :procurement_efficiency_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :shipper_user_request_status_report do
    has_permission_on :reports, :to => :request_status_report do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :shipper_user_consignment_status_report do
    has_permission_on :reports, :to => :consignment_status_report do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :shipper_user_indent_status_report do
    has_permission_on :reports, :to => :indent_status_report do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :service_provider_user_monthly_target_report do
    has_permission_on :reports, :to => :monthly_target_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_inventory_report do
    has_permission_on :reports, :to => :inventory_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_inventory_audit_report do
    has_permission_on :reports, :to => :inventory_audit_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_empty_locations_report do
    has_permission_on :reports, :to => :empty_locations_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_consignment_events_report do
    has_permission_on :reports, :to => :consignment_events_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :shipper_user_consignment_events_report do
    has_permission_on :reports, :to => :consignment_events_report do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :service_provider_user_service_provider_delivery_performance_report do
    has_permission_on :reports, :to => :service_provider_delivery_performance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :shipper_user_service_provider_delivery_performance_report do
    has_permission_on :reports, :to => :service_provider_delivery_performance_report do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :service_provider_user_customer_delivery_performance_report do
    has_permission_on :reports, :to => :customer_delivery_performance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_trip_schedule_performance_report_enhanced do
    has_permission_on :reports, :to => :trip_schedule_performance_report_enhanced do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_trip_schedule_performance_report do
    has_permission_on :reports, :to => :trip_schedule_performance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_secondary_customer_report do
    has_permission_on :reports, :to => :secondary_customer_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_service_lane_report do
    has_permission_on :reports, :to => :service_lane_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_city_report do
    has_permission_on :reports, :to => :city_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_indent_status_report do
    has_permission_on :reports, :to => :indent_status_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_vehicle_pl_report do
    has_permission_on :reports, :to => :vehicle_pl_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_pl_report do
    has_permission_on :reports, :to => :pl_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_freight_contract_report do
    has_permission_on :reports, :to => :freight_contract_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_consignment_monitoring_report do
    has_permission_on :reports, :to => :consignment_monitoring_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_trip_monitoring_report do
    has_permission_on :reports, :to => :trip_monitoring_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_zero_freight_charge_report do
    has_permission_on :reports, :to => :zero_freight_charge_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_rfp_report do
    has_permission_on :reports, :to => :rfp_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_delivery_delay_analysis_report do
    has_permission_on :reports, :to => :delivery_delay_analysis_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_freight_invoice_monitoring_report do
    has_permission_on :reports, :to => :freight_invoice_monitoring_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_vehicle_utilization_report do
    has_permission_on :reports, :to => :vehicle_utilization_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_vehicle_or_driver_performance_report do
    has_permission_on :reports, :to => :vehicle_or_driver_performance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_temperature_compliance_report do
    has_permission_on :reports, :to => :temperature_compliance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_freight_invoice_report do
    has_permission_on :reports, :to => :freight_invoice_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_revenue_report do
    has_permission_on :reports, :to => :revenue_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_vehicle_time_utilization_report do
    has_permission_on :reports, :to => :vehicle_time_utilization_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end
  
  role :service_provider_user_eway_bill_report do
    has_permission_on :reports, :to => :eway_bill_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_admin_modify_settings do
    has_permission_on :service_providers, :to => [:show, :update] do
      if_attribute :id => is {user.company_id}
    end
    has_permission_on :lanes, :to => [:manage_and_destroy, :set_distance] do
      if_attribute :service_provider_id => is {user.company_id}
    end
    has_permission_on :provided_services, :to => :manage_and_destroy do
      if_attribute :service_provider_id => is {user.company_id}
    end
    has_permission_on :periods, :to => :manage_and_destroy
  end

  role :service_provider_admin_create_customers do
    has_permission_on 'partners/partners', :to => [:create]
    has_permission_on 'partners/partners', :to => [:read, :update] do
      if_attribute :vendor_ids => contains {user.company_id}
    end
    has_permission_on ['partners/facilities', 'partners/users', 'partners/subscribed_users'], :to => [:manage] do
      if_permitted_to :update, :company
    end
    has_permission_on 'products', :to => [:manage] do
      if_attribute :vendor_ids => contains {user.company_id}
    end
  end

  role :service_provider_admin_create_vendors do
    has_permission_on 'partners/partners', :to => [:create]
    has_permission_on 'partners/partners', :to => [:read, :update] do
      if_attribute :customer_ids => contains {user.company_id}
    end
    has_permission_on ['partners/facilities', 'partners/users', 'partners/subscribed_users'], :to => [:manage] do
      if_permitted_to :update, :company
    end
  end

  role :service_provider_admin_create_branches do
    has_permission_on :facilities, :to => :manage_and_destroy do
      if_attribute :company_id => is {user.company_id}
    end
  end

  role :service_provider_admin_create_users do
    has_permission_on :users, :to => :manage_and_destroy do
      if_attribute :company_id => is {user.company_id}
      # Add more checks here..
    end
  end
  role :service_provider_admin_create_and_view_reports do
    has_permission_on :reports, :to => :service_provider_reports
  end 

  role :service_provider_user_can_force_recompute_charges do
    has_permission_on :charges, :to => :force_recompute do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_charges do
    has_permission_on :charges, :to => :multi_edit do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_charges do
    has_permission_on :charges, :to => :view do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_procurement_charges do
    has_permission_on :challans, :to => :edit_charges do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_procurement_charges do
    has_permission_on :challans, :to => :view_charges do
      if_attribute :shipper_id => is {user.company_id}
    end
  end

  role :shipper_user_edit_charges do
    has_permission_on :charges, :to => :multi_edit do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_view_charges do
    has_permission_on :charges, :to => :view do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :shipper_user_manage_rfp do
    has_permission_on :proposals, :to => :manage do
      if_attribute :customer_ids => contains {user.company_id}
    end
  end

  role :service_provider_user_manage_rfp do
    has_permission_on :proposals, :to => :incoming_index
  end

  role :service_provider_user_record_rfp_response_for_transporter do
    has_permission_on :responses, :to => :record_rfp_response_for_transporter do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_multiple_responses_from_transporter do
    has_permission_on :responses, :to => :multiple_responses_from_transporter do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_vehicle_availabilities do
    has_permission_on :vehicle_availabilities, :to => :manage do
      #if_attribute :creator_company_id => is {user.company_id}
      #if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_vehicles do
    has_permission_on :vehicles, :to => :manage do
    end
  end

  role :service_provider_user_manage_drivers do
    has_permission_on :drivers, :to => :manage do
    end
  end

  role :service_provider_user_can_edit_attached_vehicle do
    has_permission_on :attached_vehicles, :to => :manage do
    end
  end

  role :service_provider_user_can_view_attached_vehicles do
    has_permission_on :attached_vehicles, :to => :view do
    end
  end

  role :service_provider_user_can_recompute_attached_vehicle do
    has_permission_on :attached_vehicles, :to => :recompute_form do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_adjust_inventory do
    has_permission_on :inventories, :to => :adjust 
  end

  role :shipper_user_adjust_inventory do
    has_permission_on :inventories, :to => :adjust 
  end

  role :service_provider_user_view_inventory do
    has_permission_on :inventories, :to => :view 
  end

  role :shipper_user_view_inventory do
    has_permission_on :inventories, :to => :view 
  end

  role :service_provider_user_reassign_transporter do

    has_permission_on :quotes, :to => :service_provider_reassignment do
      if_attribute :shipper_id => is {user.company_id}
    end

    has_permission_on :procurements, :to => :service_provider_reassignment do
      if_attribute :booked_with_service_provider_id => is {user.company_id}
    end

    has_permission_on :manifests, :to => :service_provider_reassignment do
      if_attribute :service_provider_id => is {user.company_id}
    end

    has_permission_on :consignments, :to => :service_provider_reassignment do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_eta do
    has_permission_on :consignments, :to => [:edit_eta] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_send_message_to_c do
    has_permission_on :consignments, :to => [:send_message_to_c] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_send_message_to_sp do
    has_permission_on :consignments, :to => [:send_message_to_sp] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_branches do
    has_permission_on :settings, :to => [:manage_branches] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_primary_customers do
    has_permission_on :settings, :to => [:manage_primary_customers] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_primary_customer_facilities do
    has_permission_on :settings, :to => [:manage_primary_customer_facilities] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_secondary_customers do
    has_permission_on :settings, :to => [:manage_secondary_customers] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_vendors do
    has_permission_on :settings, :to => [:manage_vendors] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_products do
    has_permission_on :settings, :to => [:manage_products] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_manage_users do
    has_permission_on :users, :to => [:manage_users] do
      if_attribute :company_id => is {user.company_id}
      # Add more checks here..
    end
  end

  role :service_provider_user_search_consignments do 
    has_permission_on :consignments, :to => [:search_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_challan_tab do
    has_permission_on :consignments, :to => [:view_challan_tab] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_view_service_provider_challan do
    has_permission_on :consignments, :to => [:view_service_provider_challan] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_dispatch_part_load_consignments do
    has_permission_on :consignments, :to => [:can_dispatch_part_load_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_force_unload_consignments do
    has_permission_on :consignments, :to => [:can_force_unload_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_edit_service_on_consignments do
    has_permission_on :consignments, :to => [:can_edit_service_on_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_dispatch_ftl_consignments do 
    has_permission_on :consignments, :to => [:can_dispatch_ftl_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_record_location_for_consignments do
    has_permission_on :consignments, :to => [:can_record_location_for_consignments] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_settings do
    has_permission_on :ct, :to => [:settings]
    has_permission_on :ct_settings_groups, :to => [:manage_and_delete]
    has_permission_on :ct_settings_operators, :to => [:manage_and_delete, :assignment_form, :save_assignment]
    #has_permission_on :ct_settings_seats, :to => [:manage_and_delete, :bulk_edit, :assignment_by_shift, :assignment_form, :save_assignment]
    has_permission_on :ct_settings_shifts, :to => [:manage_and_delete]
    has_permission_on :ct_settings_supervisors, :to => [:manage_and_delete, :reassign]
    has_permission_on :ct_settings_task_calendars, :to => [:manage_and_delete]
    has_permission_on :ct_settings_task_types, :to => [:manage_and_delete]
    has_permission_on :ct_settings_tracking_rules, :to => [:manage_and_delete]
  end

  role :service_provider_user_ct_operator do
    has_permission_on :ct, :to => [:operator_dashboard] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_operator_v2 do
    has_permission_on :ct, :to => [:operator_dashboard_v2] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_supervisor do
    has_permission_on :ct, :to => [:supervisor_dashboard] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_supervisor_v2 do
    has_permission_on :ct, :to => [:supervisor_dashboard_v2] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_account_manager_v2 do
    has_permission_on :ct, :to => [:ct_account_manager_dashboard] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_head do
    has_permission_on :ct, :to => [:ct_head_dashboard] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_head_v2 do
    has_permission_on :ct, :to => [:ct_head_dashboard_v2] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_reports do
    has_permission_on :ct, :to => [:reports] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_consignment_content_report do
    has_permission_on :reports, :to => :consignment_content_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_vehicle_distance_utilization_report do
    has_permission_on :reports, :to => :vehicle_distance_utilization_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_close_consignment do
    has_permission_on :consignments, :to => [:close] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_split_consignment do
    has_permission_on :consignments, :to => [:split] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_upload_from_gallery do
    has_permission_on :mobile2_lrs, :to => :upload_from_gallery do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_recompute_trip_distance do
    has_permission_on :manifests, :to => :google_trip_distance do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_request_rto do
    has_permission_on :consignments, :to => :can_request_rto do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_edit_avo do
    has_permission_on :consignments, :to => :can_edit_avo do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_change_lr_number do
    has_permission_on :consignments, :to => :can_change_lr_number do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_edit_consignment_before_dispatch do
    has_permission_on :consignments, :to => [:edit_consignment_before_dispatch] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_view_vehicle_orders_tab do
    has_permission_on :consignments, :to => :can_view_vehicle_orders_tab do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_facility_pair_distance_report do
    has_permission_on :reports, :to => :facility_pair_distance_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_manage_attachment do
    has_permission_on :attachments, :to => [:can_manage_attachment] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_can_manage_lane do
    has_permission_on :lanes, :to => [:can_manage_lane] do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

  role :service_provider_user_ct_operator_logout_report do
    has_permission_on :reports, :to => :ct_operator_logout_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end
  role :service_provider_user_service_order_report do
    has_permission_on :reports, :to => :service_order_report do
      if_attribute :service_provider_id => is {user.company_id}
    end
  end

=begin
  role :service_provider_user do
    includes :guest
    has_permission_on :quote_service_provider_responses, :to=>[:manage] do
      if_attribute :service_provider_id => is {user.company_id}
    end

    has_permission_on :quotes, :to=>[:read,:update, :quote_log, :limited_quote_edit] do
      if_permitted_to :read, :quote_service_provider_response
    end

    has_permission_on :reports, :to => [:service_provider_reports]
  end
=end

end

privileges do
  # default privilege hierarchies to facilitate RESTful Rails apps
  privilege :read,              :includes => [:index, :show, :search]
  privilege :create,            :includes => [:new]
  privilege :update,            :includes => [:edit]
  privilege :delete,            :includes => [:destroy]
  privilege :manage,            :includes => [:create, :read, :update]
  privilege :manage_and_delete, :includes => [:manage, :delete]
  privilege :cancel,            :includes => [:cancel_form]
  privilege :close,             :includes => [:close_form]
  privilege :split,             :includes => [:split_form]

  privilege :quote_email, :includes =>[:send_email, :by_email]
  privilege :quote_log, :includes =>[:event_log]
  privilege :read, :quotes, :includes => [:bookings, :quote_email, :quote_email, :quote_log]
  privilege :create, :quotes, :includes =>   [ :auto_complete_for_quote_destination_input, :auto_complete_for_quote_origin_input,
                                                      :auto_complete_for_quote_product_category, :auto_complete_for_quote_pickup_area,
                                                      :auto_complete_for_quote_delivery_area]
  privilege :create, :quotes, :includes => [:addons, :confirm, :set_distance]
  privilege :book,   :reponses, :includes =>[:book, :confirm_booking, :process_booking_form, :done]
  privilege :read,   :reponses, :includes =>[:compare]
  privilege :create_pickup_request, :quotes, :includes => [:new_pickup_request, :consolidation, :consolidate, :auto_complete]

  privilege :limited_quote_edit,            :quotes, :includes =>[:set_quote_invoice_number, :set_consignment_units]
  privilege :service_provider_reassignment, :quotes, :includes => [:reassign_service_provider, :assign_new_service_provider, :reject_booked_response, :reject_booked_response_post]

  privilege :shipper_reports, :reports,            :includes => [:home, :on_time_delivery]
  privilege :service_provider_reports, :reports,     :includes => [:home, :shipments_by_customers_form, :shipment_by_customers,
                                                           :delivery_report_form, :delivery_report]


  privilege :create, 'partners/partners', :includes =>   [ :auto_complete_for_quote_destination_input, :auto_complete_facility_name, :auto_complete_for_shipper_name, :auto_complete_for_service_provider_name]
  privilege :create, 'partners/partners', :includes => [:ajax_new, :create2]

  privilege :create, 'partners/facilities', :includes =>   [ :auto_complete_for_quote_destination_input, :auto_complete_facility_name, :auto_complete_for_shipper_name, :auto_complete_for_facility_city, :ajax_edit]

  privilege :record_pickup, :consignments, :includes => [:pickup_update]
  privilege :record_delivery, :consignments, :includes => [:delivery_update]
  privilege :record_event,    :consignments, :includes => [:event_update]

  privilege :manage, :consignments, :includes =>   [:attach_doc, :doc_update]
  privilege :create, :consignments, :includes =>   [:auto_complete_for_lr_consignor_company_name, :auto_complete_for_lr_consignee_company_name, :auto_complete_for_lr_consignor_pin, :auto_complete_for_lr_consignee_pin, :auto_complete_for_lr_content_product_name]
  privilege :create, :consignments, :includes => [:new_facility_pair, :create_facility_pair]

  privilege :create, :pickup_requests, :includes  => [:auto_complete_for_quote_consignor_company_name,
                                                          :auto_complete_for_quote_consignee_company_name,
                                                          :auto_complete_for_quote_destination_input,
                                                          :auto_complete_for_quote_origin_input,
                                                          :auto_complete_for_quote_pickup_area,
                                                          :auto_complete_for_quote_delivery_area,
                                                          :auto_complete_for_consignment_content_description]

  privilege :shipper_reports, :reports, :includes => [:home, :on_time_delivery]
  privilege :service_provider_reports, :reports, :includes => [:home, :shipments_by_customers_form, :shipments_by_customers, :delivery_report_form, :delivery_report, :auto_complete_for_consignor_facility_name ]

  privilege :read, :manifests, :includes => [:lrs, :add_lrs, :remove_lr, :unload, :unload_lrs, :map, :route_plan, :sort, :cancel]

  privilege :update, :service_providers, :includes => [:services_states, :update_serviced_states, :serviced_truck_categories, :update_serviced_truck_categories, :serviced_truck_categories_index]
  privilege :update, :provided_services, :includes => [:edit_options]

  privilege :multi_edit, :charges, :includes => [:multi_update, :view]
  privilege :view, :charges, :includes => [:multi_show]

  privilege :manage, :shipper_procurements, :includes => [:consignments]
  privilege :adjust, :inventories, :includes => [:adjust_update, :view]
  privilege :view, :inventories, :includes => [:index, :audits, :move, :move_update, :get_current_quantity, :get_facility_list ]
end
