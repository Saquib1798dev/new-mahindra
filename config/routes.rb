require 'sidekiq/web'
require 'sidekiq-statistic'
  Sidekiq::Web.use Rack::Auth::Basic, "Restricted Area" do |username, password|
    secure_username = 'Mll_user'
    secure_password = 'Pass@123'
    ActiveSupport::SecurityUtils.secure_compare(username, secure_username) &
    ActiveSupport::SecurityUtils.secure_compare(password, secure_password)
  end

Migration::Application.routes.draw do

  # post 'lrs/cancel', to: 'lrs#manully_cancel_lrs', as: :cancel_lr
  # post 'lrs/cancel', to: 'lrs#bulk_dispatch_trips'
  post 'lrs/bulk_actions', to: 'lrs#bulk_actions', as: :bulk_actions
  get  'lrs/cancel_lrs', to: 'lrs#cancel_lrs', as: :cancel_lr_form

  get "delivery_feedbacks/feedback"

  post "delivery_feedbacks/create_feedback"

  get "delivery_feedbacks/feedback_submission_message"

  get '/metrics', to: 'metrics#show'


  get "delivery_feedbacks/responded"
  match "/delayed_job" => DelayedJobWeb, :anchor => false, :via => [:get, :post]

  resources :eway_apis
  resources :posts

  match '/check_list_headers/:id/populate_header_detail/:common_id/:type' => 'check_list_headers#populate_header_detail', :as => :populate_header_detail_check_list_header, via: [:get, :put, :post, :patch, :delete]
  post '/check_list_headers/:check_list_header_id/create_data_entry/:response_type_id/:response_type' => 'check_list_headers#create_data_entry', :as => :check_list_header_create_data_entry
  get '/check_list_headers/create_data_entry/:id' => "check_list_headers#show_header_detail", :as => :show_header_detail_check_list
  resources :check_list_headers do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    post :create_list_detail
    post :create_data_entry
    get :show_header_detail
    match :update_header_detail, via: [:get, :put, :post, :patch, :delete]
    member do
        get :list_header_detail
        get :get_header_detail
    end
  end

  root :to => 'sessions#new'
  match '/' => 'sessions#new', via: [:get, :put, :post, :patch, :delete]
  post 'generate_otp', to: 'sessions#generate_otp'
  get 'check_conditions_before_generate_otp', to: 'sessions#check_conditions_before_generate_otp'
  get '/resend_otp', to: 'sessions#resend_otp'
  post 'verify_otp', to: 'sessions#verify_otp'
  match '/captcha_portal' => 'sessions#new_with_captcha', :as => :new_with_captcha, via: [:get, :put, :post, :patch, :delete]
  match '/login' => 'sessions#login', :as => :login, via: [:get, :put, :post, :patch, :delete]
  match '/logout' => 'sessions#destroy', :as => :logout, via: [:get, :put, :post, :patch, :delete]
  post '/login/captcha' => 'sessions#create_with_captcha', :as => :create_with_captcha
  #match '/tracking' => 'ui_consignments#track_shipment', :as => :tracking, :method => :any, via: [:get, :put, :post, :patch, :delete]
  match '/tracking' => 'consignments#track_shipment', :as => :tracking, :method => :any, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/dashboard' => 'mobile/dashboard#index', :as => :mobile_dashboard, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/loading_supervisors' => 'mobile/loading_supervisors#index', :as => :loading_supervisor, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/ls/list_lr_detail' => 'mobile/loading_supervisors#list_lr_detail', :as => :list_lr_detail, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/ls/edit_vehicles' => 'mobile/loading_supervisors#edit_vehicles', :as => :mobile_edit_vehicles, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/ls/update_vehicles' => 'mobile/loading_supervisors#update_vehicles', :as => :mobile_update_vehicles, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/ls/create_lr' => 'mobile/loading_supervisors#create_lr', :as => :mobile_create_lr, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/ls/manage_dispatch' => 'mobile/loading_supervisors#manage_dispatch', :as => :mobile_manage_dispatch, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/record_pickup' => 'mobile/lrs#record_pickup', :as => :mobile_record_pickup_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/create_lrs' => 'mobile/lrs#create_lrs', :as => :mobile_create_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/update_pickup' => 'mobile/lrs#update_pickup', :as => :mobile_update_pickup_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/record_delivery(/:barcode)' => 'mobile/lrs#record_delivery', :as => :mobile_record_delivery_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/update_delivery' => 'mobile/lrs#update_delivery', :as => :mobile_update_delivery_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/record_pod(/:barcode)' => 'mobile/lrs#record_pod', :as => :mobile_record_pod_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/update_pod' => 'mobile/lrs#update_pod', :as => :mobile_update_pod_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/record_secondary' => 'mobile/lrs#record_secondary', :as => :mobile_record_secondary_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/update_secondary' => 'mobile/lrs#update_secondary', :as => :mobile_update_secondary_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/get_procurement_info' => 'mobile/lrs#get_procurement_info', :as => :mobile_get_procurement_info_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/validate_manifest_for_secondary' => 'mobile/lrs#validate_manifest_for_secondary', :as => :mobile_validate_manifest_for_secondary_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/validate_manifest_for_loading' => 'mobile/lrs#validate_manifest_for_loading', :as => :mobile_validate_manifest_for_loading_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/validate_manifest_for_unloading' => 'mobile/lrs#validate_manifest_for_unloading', :as => :mobile_validate_manifest_for_unloading_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/unload_trailer' => 'mobile/lrs#unload_trailer', :as => :mobile_unload_trailer_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/unload_trailer_update' => 'mobile/lrs#unload_trailer_update', :as => :mobile_unload_trailer_update_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/validate_unload_trailer' => 'mobile/lrs#validate_unload_trailer', :as => :mobile_validate_unload_trailer_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/load_trailer' => 'mobile/lrs#load_trailer', :as => :mobile_load_trailer_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/load_trailer_update' => 'mobile/lrs#load_trailer_update', :as => :mobile_load_trailer_update_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/validate_load_trailer' => 'mobile/lrs#validate_load_trailer', :as => :mobile_validate_load_trailer_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/load_trailer_by_package_scan' => 'mobile/lrs#load_trailer_by_package_scan', :as => :mobile_load_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/unload_trailer_by_package_scan' => 'mobile/lrs#unload_trailer_by_package_scan', :as => :mobile_unload_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/new_manifest_lr' => 'mobile/lrs#new_manifest_lr', :as => :mobile_new_manifest_lr, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/create_manifest_lr' => 'mobile/lrs#create_manifest_lr', :as => :mobile_create_manifest_lr, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/manifest_lrs_record_delivery/:manifest_id' => 'mobile/lrs#manifest_lrs_record_delivery', :as => :mobile_manifest_lrs_record_delivery, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/manifest_lrs_update_delivery' => 'mobile/lrs#manifest_lrs_update_delivery', :as => :mobile_manifest_lrs_update_delivery, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/lrs/get_lr_number_scan' => 'mobile/lrs#get_lr_number_scan', :as => :mobile_get_lr_number_scan, via: [:get, :put, :post, :patch, :delete]

  match '/mobile/inventories/move_inventory' => 'mobile/inventories#move_inventory', :as => :mobile_move_inventories, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/inventories/putaway_inventory' => 'mobile/inventories#putaway_inventory', :as => :mobile_putaway_inventories, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/inventories/putaway_store_front_inventory' => 'mobile/inventories#putaway_store_front_inventory', :as => :mobile_putaway_store_front_inventories, via: [:get, :put, :post, :patch, :delete]

  match '/mobile/manifests/new' => 'mobile/manifests#new', :as => :mobile_trip_new, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/index' => 'mobile/manifests#index', :as => :mobile_trips, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/search' => 'mobile/manifests#search', :as => :mobile_trips_search, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/get_vehicle_number' => 'mobile/manifests#get_vehicle_number', :as => :mobile_trips_get_vehicle_number, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/create' => 'mobile/manifests#create', :as => :mobile_trip_create, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/user_trips' => 'mobile/manifests#user_trips', :as => :mobile_manage_trip_index, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id/show' => 'mobile/manifests#show', :as => :mobile_trip_show, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id' => 'mobile/manifests#trip', :as => :mobile_manage_trip, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/auto_completes/driver_name' => 'mobile/auto_completes#driver_name', :as => :mobile_auto_complete_driver_name, :via => :get
  match '/mobile/manifests/:manifest_id/close' => 'mobile/manifests#close', :as => :mobile_trip_close, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id/check_list' => 'mobile/manifests#check_list', :as => :mobile_trip_check_list, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id/update_close' => 'mobile/manifests#update_close', :as => :mobile_trip_update_close, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id/dispatch_trip' => 'mobile/manifests#dispatch_trip', :as => :mobile_trip_dispatch_trip, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/dispatch_form(/:manifest_id)' => 'mobile/manifests#dispatch_form', :as => :mobile_manage_trip_dispatch_form, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/dispatch_update(/:manifest_id)' => 'mobile/manifests#dispatch_update', :as => :mobile_manage_trip_dispatch_update, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/:manifest_id/update_check_list' => 'mobile/manifests#update_check_list', :as => :mobile_trip_update_check_list, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/manifests/manifest_delivery_lrs/:manifest_id' => 'mobile/manifests#manifest_delivery_lrs', :as => :mobile_manage_trip_delivery_lrs, via: [:get, :put, :post, :patch, :delete]

  match '/mobile/attachments/new' => 'mobile/attachments#new', :as => :mobile_attachments_new, via: [:get, :put, :post, :patch, :delete]
  match '/mobile/attachments/create' => 'mobile/attachments#create', :as => :mobile_attachments_create, via: [:get, :put, :post, :patch, :delete]
  match '/admin' => 'admin/staffs#index', :as => :admin, via: [:get, :put, :post, :patch, :delete]
  #match '/admin/tasks' => 'admin/tasks#index', :as => :admin_tasks, via: [:get, :put, :post, :patch, :delete]
  match 'admin/settings' => 'admin/tasks#settings', :as => :admin_settings, via: [:get, :put, :post, :patch, :delete]
  match '/dashboard' => 'dashboard#index', :as => :dashboard, via: [:get, :put, :post, :patch, :delete]
  match '/search' => 'dashboard#search', :as => :search, via: [:get, :put, :post, :patch, :delete]
  match '/quick_search' => 'dashboard#quick_search', :as => :quick_search, via: [:get, :put, :post, :patch, :delete]
  match '/bulk_recompute_form' => 'dashboard#bulk_recompute_form', :as => :bulk_recompute_form, via: [:get, :put, :post, :patch, :delete]
  match '/bulk_recompute' => 'dashboard#bulk_recompute', :as => :bulk_recompute, via: [:get, :put, :post, :patch, :delete]
  match '/fetch_contracts' => 'dashboard#fetch_contracts', :as => :fetch_contracts, via: [:get, :put, :post, :patch, :delete]


  match '/email_multiple_lrs_form' => 'dashboard#email_multiple_lrs_form', :as => :email_multiple_lrs_form, via: [:get, :put, :post, :patch, :delete]
  match '/email_multiple_lrs' => 'dashboard#email_multiple_lrs', :as => :email_multiple_lrs, via: [:get, :put, :post, :patch, :delete]
  match '/settings' => 'dashboard#settings', :as => :settings, via: [:get, :put, :post, :patch, :delete]
  match '/feedback' => 'dashboard#feedback', :as => :feedback, via: [:get, :put, :post, :patch, :delete]
  match '/submit_feedback' => 'dashboard#submit_feedback', :as => :submit_feedback, via: [:get, :put, :post, :patch, :delete]
  match '/help' => 'dashboard#help', :as => :help, via: [:get, :put, :post, :patch, :delete]
  match '/coming_soon' => 'sessions#feature_not_available', :as => :coming_soon, via: [:get, :put, :post, :patch, :delete]
  match '/lanes/:id/set_distance' => 'lanes#set_distance', :as => :lane_set_distance, via: [:get, :put, :post, :patch, :delete]
  match '/simple_captcha/:action' => 'simple_captcha#index', :as => :simple_captcha, via: [:get, :put, :post, :patch, :delete]
  match '/admin/new_sp' => 'admin/users#new_sp', :as => :new_sp, via: [:get, :put, :post, :patch, :delete]
  match '/admin/create_sp' => 'admin/users#create_sp', :as => :create_sp, via: [:get, :put, :post, :patch, :delete]
  match 'reports' => 'reports#home', :as => :reports, via: [:get, :put, :post, :patch, :delete]
  match 'delivery_summary_report' => 'reports#delivery_summary_report', :as => :delivery_summary_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/delivery_report' => 'reports#delivery_report', :as => :delivery_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/proc_efficiency_report' => 'reports#proc_efficiency_report', :as => :proc_efficiency_report, via: [:get, :put, :post, :patch, :delete]
  match 'cost_contributers_list' => 'reports#cost_contributers_list', :as => :cost_contributers_list, :via => :get
  match '/reports/monthly_target_report' => 'reports#monthly_target_report', :as => :monthly_target_report, via: [:get, :put, :post, :patch, :delete]
  match 'shipment_summary_report' => 'reports#shipment_summary_report', :as => :shipment_summary_report, via: [:get, :put, :post, :patch, :delete]
  match 'secondary_lr_or_challan_report' => 'reports#secondary_lr_or_challan_report', :as => :secondary_lr_or_challan_report, via: [:get, :put, :post, :patch, :delete]
  match 'request_status_report' => 'reports#request_status_report', :as => :request_status_report, via: [:get, :put, :post, :patch, :delete]
  match 'consignment_status_report' => 'reports#consignment_status_report', :as => :consignment_status_report, via: [:get, :put, :post, :patch, :delete]
  match 'consignment_events_report' => 'reports#consignment_events_report', :as => :consignment_events_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/inventory_audit_report' => 'reports#inventory_audit_report', :as => :inventory_audit_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/inventory_report' => 'reports#inventory_report', :as => :inventory_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/empty_locations_report' => 'reports#empty_locations_report', :as => :empty_locations_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/download_report_zip' => 'reports#download_report_zip', :as => :download_report_zip, via: [:get, :put, :post, :patch, :delete]
  match 'service_provider_delivery_performance_report' => 'reports#service_provider_delivery_performance_report', :as => :service_provider_delivery_performance_report, via: [:get, :put, :post, :patch, :delete]
  match 'customer_delivery_performance_report' => 'reports#customer_delivery_performance_report', :as => :customer_delivery_performance_report, via: [:get, :put, :post, :patch, :delete]
  match 'delivery_performance_report_consignment_list' => 'reports#delivery_performance_report_consignment_list', :as => :delivery_performance_report_consignment_list, :via => :get
  match 'vehicle_pl_report_trip_list' => 'reports#vehicle_pl_report_trip_list', :as =>:vehicle_pl_report_trip_list, :via => :get
  match 'trip_schedule_performance_report' => 'reports#trip_schedule_performance_report', :as => :trip_schedule_performance_report, via: [:get, :put, :post, :patch, :delete]
  match 'trip_schedule_performance_report_enhanced' => 'reports#trip_schedule_performance_report_enhanced', :as => :trip_schedule_performance_report_enhanced, via: [:get, :put, :post, :patch, :delete]
  match 'secondary_customer_report' => 'reports#secondary_customer_report', :as => :secondary_customer_report, via: [:get, :put, :post, :patch, :delete]
  match 'service_lane_report' => 'reports#service_lane_report', :as => :service_lane_report, via: [:get, :put, :post, :patch, :delete]
  match 'city_report' => 'reports#city_report', :as => :city_report, via: [:get, :put, :post, :patch, :delete]
  match 'consignment_monitoring_report' => 'reports#consignment_monitoring_report', :as => :consignment_monitoring_report, via: [:get, :put, :post, :patch, :delete]
  match 'consignment_monitoring_report_lr_list' => 'reports#consignment_monitoring_report_lr_list', :as => :consignment_monitoring_report_lr_list, via: [:get, :put, :post, :patch, :delete]
  match 'trip_monitoring_report' => 'reports#trip_monitoring_report', :as => :trip_monitoring_report, via: [:get, :put, :post, :patch, :delete]
  match 'trip_monitoring_report_trip_list' => 'reports#trip_monitoring_report_trip_list', :as => :trip_monitoring_report_trip_list, via: [:get, :put, :post, :patch, :delete]
  match 'freight_invoice_monitoring_report' => 'reports#freight_invoice_monitoring_report', :as => :freight_invoice_monitoring_report, via: [:get, :put, :post, :patch, :delete]
  match 'freight_invoice_monitoring_report_lr_list' => 'reports#freight_invoice_monitoring_report_lr_list', :as => :freight_invoice_monitoring_report_lr_list, via: [:get, :put, :post, :patch, :delete]
  match 'freight_contract_report' => 'reports#freight_contract_report', :as => :freight_contract_report, via: [:get, :put, :post, :patch, :delete]
  match 'zero_freight_charge_report' => 'reports#zero_freight_charge_report', :as => :zero_freight_charge_report, via: [:get, :put, :post, :patch, :delete]
  match 'rfp_report' => 'reports#rfp_report', :as => :rfp_report, via: [:get, :put, :post, :patch, :delete]
  match 'delivery_delay_analysis_report' => 'reports#delivery_delay_analysis_report', :as => :delivery_delay_analysis_report, via: [:get, :put, :post, :patch, :delete]
  match 'delivery_delay_analysis_consignment_list' => 'reports#delivery_delay_analysis_consignment_list', :as => :delivery_delay_analysis_consignment_list, :via => :get
  match 'vehicle_utilization_report' => 'reports#vehicle_utilization_report', :as => :vehicle_utilization_report, via: [:get, :put, :post, :patch, :delete]
  match 'vehicle_or_driver_performance_report' => 'reports#vehicle_or_driver_performance_report', :as => :vehicle_or_driver_performance_report, via: [:get, :put, :post, :patch, :delete]
  match 'vehicle_or_driver_performance_report_trip_list' => 'reports#vehicle_or_driver_performance_report_trip_list', :as => :vehicle_or_driver_performance_report_trip_list, via: [:get, :put, :post, :patch, :delete]
  match 'temperature_compliance_report' => 'reports#temperature_compliance_report', :as => :temperature_compliance_report, via: [:get, :put, :post, :patch, :delete]
  match 'freight_invoice_report' => 'reports#freight_invoice_report', :as => :freight_invoice_report, via: [:get, :put, :post, :patch, :delete]
  match 'revenue_report' => 'reports#revenue_report', :as => :revenue_report, via: [:get, :put, :post, :patch, :delete]
  match 'vehicle_pl_report' => 'reports#vehicle_pl_report', :as => :vehicle_pl_report, via: [:get, :put, :post, :patch, :delete]
  match 'pl_report' => 'reports#pl_report', :as => :pl_report, via: [:get, :put, :post, :patch, :delete]
  match 'pl_report_list' => 'reports#pl_report_list', :as => :pl_report_list, via: [:get, :put, :post, :patch, :delete]
  match 'eway_bill_report' => 'reports#eway_bill_report', :as => :eway_bill_report, via: [:get, :put, :post, :patch, :delete]
  match 'facility_pair_distance_report' => 'reports#facility_pair_distance_report', :as => :facility_pair_distance_report, via: [:get, :put, :post, :patch, :delete]
  match 'indent_status_report' => 'reports#indent_status_report', :as => :indent_status_report, via: [:get, :put, :post, :patch, :delete]
  match 'indent_status_report_list' => 'reports#indent_status_report_list', :as => :indent_status_report_list, via: [:get, :put, :post, :patch, :delete]
  match 'operator_logout_report' => 'reports#operator_logout_report', :as => :operator_logout_report, via: [:get, :put, :post, :patch, :delete]
  match 'service_order_report' => 'reports#service_order_report', :as => :service_order_report, via: [:get, :post]
  match 'populate_supplementary_services_list' => 'reports#populate_supplementary_services_list', :as => :populate_supplementary_services_list, via: [:get, :post]
 

  get :send_report, to: 'reports#send_report', as: :send_report
  match '/transporters' => 'shippers#service_provider_list', :as => :transporters, via: [:get, :put, :post, :patch, :delete]
  match '/performance_rating' => 'dashboard#performance_rating', :as => :performance_rating, via: [:get, :put, :post, :patch, :delete]
  match '/sms/inbound/:key' => 'inbound_sms#inbound', :as => :inbound_sms, via: [:get, :put, :post, :patch, :delete]
  match '/update_subscription_table' => 'notification_subscriptions#update_subscription_table', :as => :update_subscription_table, via: [:get, :put, :post, :patch, :delete]
  match '/update_users_notifcation_attributes' => 'notification_subscriptions#update_users_notification_attributes', :as => :update_users_notification_attributes, via: [:get, :put, :post, :patch, :delete]
  # match ':controller/:action' => '#index', :as => :auto_complete, :constraints => { :action => /auto_complete_for_\S+/ }, :via => :get
  # Need to test this
  get ':controller/:action', constraints: { action: /auto_complete_for_\S+/ }, as: :auto_complete, action: :index
  match 'vehicle_time_utilization_report' => 'reports#vehicle_time_utilization_report', :as => :vehicle_time_utilization_report, via: [:get, :put, :post, :patch, :delete]
  match 'vehicle_time_utilization_report_list' => 'reports#vehicle_time_utilization_report_list', :as => :vehicle_time_utilization_report_list, via: [:get, :put, :post, :patch, :delete]
  match '/reports/consignment_content_report' => 'reports#consignment_content_report', :as => :consignment_content_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/vehicle_distance_utilization_report' => 'reports#vehicle_distance_utilization_report', :as => :vehicle_distance_utilization_report, via: [:get, :put, :post, :patch, :delete]
  match '/reports/vehicle_distance_utilization_report_challan_list' => 'reports#vehicle_distance_utilization_report_challan_list', :as => :vehicle_distance_utilization_report_challan_list, via: [:get, :put, :post, :patch, :delete]
  match '/integration/users/authenticate' => 'integration/users#authenticate', :as => :authenticate_token_integration_users, :via => [:post]
  match '/integration/analytics/consignments/list' => 'integration/analytics/consignments#list', :as => :integration_analytics_consignment_list, :via => [:post, :get]
  match '/integration/analytics/challans/list' => 'integration/analytics/challans#list', :as => :integration_analytics_challans_list, :via => [:post, :get]
  match '/integration/analytics/invoices/list' => 'integration/analytics/invoices#list', :as => :integration_analytics_invoices_list, :via => [:post, :get]
  match '/integration/analytics/invoice_details/list' => 'integration/analytics/invoice_details#list', :as => :integration_analytics_invoice_details_list, :via => [:post, :get]
  match '/integration/analytics/analytics/sweep' => 'integration/analytics/analytics#sweep', :as => :integration_analytics_analytics_sweep, :via => [:post]
######## mobile2 routes begin
  match '/mobile2/new_with_captcha' => 'mobile2/sessions#new_with_captcha', :as => :mobile2_new_with_captcha, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/download_apks' => 'mobile2/sessions#download_apks', :as => :mobile2_download_apks, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/login' => 'mobile2/sessions#login', :as => :mobile2_login, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/logout' => 'mobile2/sessions#destroy', :as => :mobile2_logout, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2' => 'mobile2/sessions#new', :as => :mobile2  , via: [:get, :put, :post, :patch, :delete]
  match '/mobile' => 'mobile2/sessions#new', :as => :mobile, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/attachments/new' => 'mobile2/attachments#new', :as => :mobile2_attachments_new, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/attachments/create' => 'mobile2/attachments#create', :as => :mobile2_attachments_create, via: [:get, :put, :post, :patch, :delete]
  match '/mobile2/attachments/destroy' => 'mobile2/attachments#destroy', :as => :mobile2_attachments_destory, via: [:get, :put, :post, :patch, :delete]
  match 'mobile2/sessions/acceptance' => 'mobile2/sessions#acceptance',  via: [:get, :put, :post, :patch, :delete]
  post  '/mobile2/create_with_captcha' => 'mobile2/sessions#create_with_captcha', :as => :mobile2_create_with_captcha
  # match '/mobile2/lrs/record_delivery(/:barcode)' => 'mobile2/lrs#record_delivery', :as => :mobile2_record_delivery_lrs, via: [:get, :put, :post, :patch, :delete]

  namespace :mobile2 do
    resource :session do
      post :secure
    end
    match '/dashboard' => 'dashboard#index', via: [:get, :put, :post, :patch, :delete]
    resources :lrs do
      collection do
        get 'entry_form'
        get 'confirm_deps'
        get 'deps_lr_packages'
        get 'deps_lr_images'
        get 'entry'
        get :scan_record_pickup
        get :scan_update_pickup
        match :remove_deps_packages, via: [:get, :put, :post, :patch, :delete]
        match :temp_deps_images_create, via: [:put, :post, :patch, :delete]
        match :temp_deps_image_delete, via: [:delete]
        match :load_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :unload_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :add_load_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :update_add_load_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :add_unload_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :update_add_unload_trailer_by_package_scan, via: [:get, :put, :post, :patch, :delete]
        match :attach_pod, via: [:get, :put, :post, :patch, :delete]
        get :package_label_lr_entry
        get :package_label_display
        match :package_label_update, via: [:get, :put, :post, :patch, :delete]
        get :lr_entry_pod_attachments
        get :get_pod_attached_lr
        get :record_location_lr_entry
        get :check_lr_record_location
        get :consignment_lookup_form
        get :consignment_lookup
        get :consignment_record
        get :master_pack_box
        get :create_master_box_for_items
      end
      member do
        get :record_pickup
        get 'attempt'
        get 'deliver'
        get :scan_delivery_packages
        put :update_pickup
        put :update_pickup_attempt
        put 'update_attempt'
        put 'update_deliver'
        get :record_payment
        get :show_payment
        get :refresh_pg_payment
        put :update_payment
        put :upload_attachment
        put :add_more_attachments
        put :update_delivery_packages
        match :record_location_update, via: [:get, :put, :post, :patch, :delete]
        get :new_additional_lr
        post :create_additional_lr
        get :mobile_print
        get :get_package_label_print_layout
      end
    end

    resources :users do
    member do
      get :profile 
      put :change_password
      put :change_expired_password
      put :change_profile
      get :password
    end 
    collection do
      get :forgot_password
      post :reset_password_by_email
      get :reset_expired_password
    end    
    end

    resources :manifests do
      member do
        match 'assign_vehicle_driver', via: [:get, :put, :post, :patch, :delete]
        match 'trip_details', via: [:get, :put, :post, :patch, :delete]
        match 'lr', via: [:get, :put, :post, :patch, :delete]
        match 'dispatch_trip_form', via: [:get, :put, :post, :patch, :delete]
        put 'dispatch_trip'
        match 'get_vehicle_number_scan', via: [:get, :put, :post, :patch, :delete]
        match 'get_lr_number_scan', via: [:get, :put, :post, :patch, :delete]
        match 'get_seal_number_by_scan', via: [:get, :put, :post, :patch, :delete]
        match 'get_seal_number2_by_scan', via: [:get, :put, :post, :patch, :delete]
        get  'lr_details' 
        get  :consignor_lrs_count_list
        get  'lrs_list'
        get :place_vehicle
        get :manifest_numbers_filter
        match 'update_event', via: [:get, :put, :post, :patch, :delete]
        match 'update_close_form', via: [:get, :put, :post, :patch, :delete]
        match 'update_close', via: [:get, :put, :post, :patch, :delete]
        match 'vehicle_arrived_event_form', via: [:get, :put, :post, :patch, :delete]
        match 'create_vehicle_arrived_event', via: [:get, :put, :post, :patch, :delete]
        get 'add_lr_dispatch_trip'
        match 'add_lr_dispatch_trip_execute', via: [:get, :put, :post, :patch, :delete]
      end
      collection do
        post :bulk_unload_consignment
        match 'create_trip', via: [:get, :put, :post, :patch, :delete]
        match 'get_vehicle_number', via: [:get, :put, :post, :patch, :delete]
        match 'eventable_entry_form', via: [:get, :put, :post, :patch, :delete]
        match 'record_event_form', via: [:get, :put, :post, :patch, :delete]
        put 'create_challan_procurement'
        match 'update_vehicle_truck_category', via: [:get, :put, :post, :patch, :delete]
        put 'add_edit_driver'
        match 'driver_is_exist', via: [:get, :put, :post, :patch, :delete]
        post 'create_lr'
        post 'attachments'
        match 'lane_service_list', via: [:get, :put, :post, :patch, :delete]
        match 'fetch_generic_trip_org_dest', via: [:get, :put, :post, :patch, :delete]
        match 'fetch_valid_lanes_for_trip_type', via: [:get, :put, :post, :patch, :delete]
        match 'add_lr_contents_to_consignment', via: [:get, :put, :post, :patch, :delete]
        get 'first_step_errors'
      end
    end

    resources :auto_completes do
      collection do
        match 'vehicles', via: [:get, :put, :post, :patch, :delete]
        get 'consignment_product_name'
      end
    end

    resources :inspect_vehicles do 
      collection do
        get 'inspect_vehicle_list'
        match 'vehicle_check_list_detail_link', via: [:get, :put, :post, :patch, :delete]
        match 'vehicle_check_list_form', via: [:get, :put, :post, :patch, :delete]
        get 'vehicles'
        match 'get_vehicle_number_scan', via: [:get, :put, :post, :patch, :delete]
        match 'inspect_vehicle_details', via: [:get, :put, :post, :patch, :delete]
        post 'create_vehicle'
        post 'create_data_entry'
        match :add_edit_subsribed_vehicle, via: [:get, :put, :post, :patch, :delete]
      end
    end

    resources :loading_supervisors do
      collection do
        get :lrs_list
        get :edit_vehicle
        put :update_vehicles
        get :new_lr
        post :create_lr
        get :manage_dispatch
        get :dispatch_form
        post :event_update
        post :attachments
        get :place_vehicle
        get :email_form
        get :email_lrs_form
        post :email
        get :print
        get :indent_tab
        get :refresh_permits_list
        get :new_challan
        post :create_challan
        match 'driver_is_exist', via: [:get, :put, :post, :patch, :delete]
        put 'add_edit_driver'
        match 'attach_pod_redirect', via: [:get, :put, :post, :patch, :delete]
        get :get_vehicle_number
      end
      member do
        get :get_vehicle_number_scan
        get :get_lr_number_scan
      end
    end

    resources :deps_incidents do
      collection do 
        get :record_excess_deps_trip_form
        get :scan_excess_package_labels
        get :get_package_info
        put :record_excess
        put :create_deps_from_manifest_unload
        put :create_manifest_deps_packages_from_manifest_unload
        put :confirm_deps
        get :get_lr_numbers_for_excess
        get :search
      end
    end



    resources :pincodes do
      collection do
        get :pincode_enquiry_form
        get :pincode_enquiry_details
      end
    end

    resources :vehicle_availabilities do
      collection do
        get :get_gate_details_for_facility
        get :get_check_out_gate_details_for_facility
        get :get_vehicle_details
        get :get_checkin_vehicle_details
        get :get_driver_if_exist
        put :update_checkin_details
        get :get_list_of_approvals
        put :allow_check_in_for_approved_vehicle
        put :allow_check_out_for_approved_vehicle
        get :register_new_vehicle_form
        put :update_new_vehicle_details
        get :enter_vehicle_detail_form
        get :vehicle_check_out
        get :vehicle_check_out_form
        put :update_checkout_details
      end
      member do
      end
    end

    resources :dock_records do
      collection do
        put :record_dock
        get :get_vehicle_details
      end
      member do
      end
    end

  end
######## mobile2 routes end

  resource :session do
    post :secure
    get :switch_session
  end
  namespace :mobile do
    resource :phone_geolocations, :except => [:index, :show, :edit, :update, :new, :create, :destroy] do
      member do
        get :track
        get :start
      end
    end
  end

  namespace :admin do
    resources :messages
    resources :cities do
      match :city_aliases, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :new_alias, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :add_alias, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :edit_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
      
      match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :home
      end
    end
    get 'waypoints/mapping/:id', to: 'waypoints#show_mapping'
    delete 'waypoints/mapping/:id', to: 'waypoints#delete_city_pair'
    resources :waypoints do
      match :mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :rearrange_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :refresh_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :update_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :add_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :create_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :delete_mapping, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :add_city_pair, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :create_city_pair, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end
    resources :pin_codes do
      match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :home
      end
    end
    resources :category_codes do
      match :update_references, :on=> :collection, via: [:get, :put, :post, :patch, :delete]
    end
    resources :template_masters, :only => [:show, :create, :index, :new,  :edit, :update,:destroy] do
      match :update_template_sub_types,  :on => :collection, via: [:get, :put, :post, :patch, :delete]
    end   
    resources :company_analytics_configs, :only => [:edit, :update, :new, :create, :show] do
      match :create_analytics_view, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :new_edit_analytics_view, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :destroy_analytics_view, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :new_pulse_config, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :create_pulse_config, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :enable_or_disable_pulse_config, on: :member, via: [:get, :put, :post, :patch, :delete]
    end 
    resources :custom_reports
    resources :documentations
    resources :hubs
    resources :services    
    resources :truck_sizes
    resources :truck_types
    resources :staffs
    resources :shipx_customers, :only => [:index, :destroy, :create]
    resources :special_services do
      collection do
        get :refresh_charge_types
      end
    end
    resources :truck_categories do
      collection do
        get :list
      end
    end
    resources :company_privileges do
      match :update_subscribed_privileges, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :edit_subscribed_privileges
      end
    end
    resources :companies do
      match :update_subscribed_service_categories, :on => :member, via: [:get, :put, :post, :patch, :delete]
      member do
        get :edit_subscribed_service_categories
      end
    end
    resources :service_providers do
      match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      member do
        put :approve
        put :decline
        put :suspend
        put :activate
      end
      resources :facilities
      resources :users
    end
    resources :shippers do
      match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      member do
        put :approve
        put :decline
        put :suspend
        put :activate
      end
      resources :facilities
      resources :users

    end
    resources :quotes do
      match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :bookings, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :send_sms_to_sp, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :send_email, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :closing_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :send_email_to_sp, :on => :member, via: [:get, :put, :post, :patch, :delete]
      member do
        get :by_email
        get :sp_email_form
        put :close
        get :sp_sms_form
      end
      resources :responses do
        match :process_booking_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
        
        member do
          get :book
        end
      end
    end;
    resource :tasks, :only => [:index] do
      match :database, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :clear_all, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :clear_transactional, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :update_search_index, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :cache_clear, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :rebuild_search_index, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :misc, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    end
    resources :hold_types do
      match :update_prohibit_actions, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :get_prohibit_actions
      end
    end
    resources :extensions
  end
  resources :extensions, :only => [:index, :destroy]

  resources :extensions

  resources :payment_tids, :only => [:index, :destroy, :edit, :new, :create, :update]  do
    match :activate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :deactivate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :default_config, :on => :collection, via: [:get]
  end

  resources :payment_tid_relationships, :only => [:index, :destroy, :create, :new]

  resources :subscribed_charges
  
  resources :payment_accounts, :only => [:show, :create, :index, :new,  :edit, :update]  do 
    match :activate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :deactivate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :event_details, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :ledgers, :only => [:show, :create, :index, :new,  :edit, :update]  do 
    match :activate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :deactivate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :passbook, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :dashboard, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    member do
      get :audits
    end
  end

  resources :sso, :only => [] do
    match :init, :on => :member, via: [:get]
    match :login, :on => :member, via: [:post]
    match :mobile2, :on=> :member, via: [:get]
    match :metadata, :on => :member, via: [:get]
    match :logout, :on => :member, via: [:get, :post]
  end

  resources :provision_periods, :only => [:index, :show] do
    member do 
      get :close_form
      put :close
      get :all_provision_details
      get :get_facilities_list
      get :get_internal_order_list
    end
    # resources :provision_headers, :except => [:delete] do
    #   member do
    #     put :post_header
    #   end
    #   resources :batch_headers, :except => [:delete] do
    #   end
    # end
  end
  resources :provision_details, :only => [:index, :show, :edit, :update] do
    member do
      get :provision_retrigger
      get :provision_close
    end
  end


  resources :internal_orders, :only => [:show, :index] do
    collection do
      get :criteria
    end
    member do
      get :contracts
    end
  end

  resources :company_groups do
    collection do
      get :search
      get :ajax_new
      post :ajax_create
    end
  end

  resources :contracts do
    match :create_customer_lane, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_rates, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_minimum_charges, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :search_rating_rule, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :inheritable_contracts_list, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :create_fuel_charge, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :dph_recompute, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_new_revision_rating_rules, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_code_for_fuel_location, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :destroy_customer_lane
      get :edit_rates
      get :contract_audits
      get :edit_minimum_charges
      get :customer_lanes
      get :show_rates
      get :new_customer_lane
      get :new_fuel_charge
      get :dph_recompute_form
      get :new_revision_rating_rules
      get :new_code_for_fuel_location
      get :close_form
      put :close
      get :suspend_form
      put :suspend
      get :activate_form
      put :activate
      get :configure_distance
      patch :update_configuration
      get :get_all_events
    end
    collection do
      get :fetch_live_details
      get :manage_contracts
      get :fetch_contracts
      get :fetch_shippers_and_data
      post :save_draft
    end
     member do
      get 'fetch_saved_data' # This adds a route for the fetch_saved_data action
    end
    resources :rating_rules do
      match :refresh_form, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :update_rating_rule, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :create_or_revise_rates, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :revise_rate, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :related_rules, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :get_all_related_rules, :on => :member, via: [:get, :put, :post, :patch, :delete]
      collection do
        post :multi_save
      end
    end
    resources :freight_charge_revisions do
      match :update_contract, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end
  end
  resources :schedules
  resources :distances
  resources :checklists , :only => [:index, :new, :create, :destroy] do
    collection do
      get :update_list
      get :create_invoice
    end
  end
  resources :shippers, :only => [:edit, :update, :show] do
    member do
      match :create_available_shipper_services, via: [:get, :put, :post, :patch, :delete]
      match :create_available_shipper_truck_categories, via: [:get, :put, :post, :patch, :delete]
      match :create_shipper_service_options, via: [:get, :put, :post, :patch, :delete]
      match :update_shipper_service_options, via: [:get, :put, :post, :patch, :delete]

      get   :fetch_shipper_services
      get   :fetch_shipper_truck_categories
      get   :fetch_shipper_service_options
    end
    resources :subscribed_services do
    member do
        get :edit_options
        get :product_list
        get :add_products
        get :remove_products
        post :update_products
        #get :service_list_for_disable
        #get :disable_service
        #get :enable_service
      end
    end

    member do
      get :subscribed_truck_categories
      put :update_subscribed_truck_categories
      get :update_shipper
     
    end
    resources :products, :except => [:destroy] do
      match :deactivate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    end
    resources :allowable_excursions
    resources :appointment_slots
  end

  resources :supplementary_services, :only => [] do
    collection do
      get :manage
      get :subscribed_charges
    end
  end

  resources :service_orders do
    member do
      get :print
    end
  end

  resources :service_providers, :only => [:edit, :update, :show] do
    match :update_serviced_states, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_serviced_truck_categories, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_available_serviced_truck_categories, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_available_provided_services, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_serviced_truck_category, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :serviced_states
      get :serviced_truck_categories_index
      get :serviced_truck_categories
      get :fetch_provided_services
      get :fetch_provider_service_options
      put :create_provider_service_options
      get :fetch_serviced_truck_categories
      put :update_provider_service_options
      get :update_service_provider
      get :configure_serviced_truck_category
    end
    resources :regions do
      member do
        post :add_region_details
        delete :delete_details
      end
    end
    resources :appointment_slots
    resources :serviced_states, only: [:show, :edit, :update] do
      member do 
        get :edit_calendar
        put :update_calendar
      end
    end

    resources :lanes do
      collection do
        get :planner
        get :apply_filter
        get :fetch_appointment_slots
      end
      match :update_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :rearrange_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :schedule, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :create_cluster_plans, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :update_cluster_plans, :on => :member, via: [:get, :put, :post, :patch, :delete]
      member do
        get :stop_sequence
        get :audits
        get :active_manifests
        get :add_stops_for_lane
        get :planner_content
        put :update_stop
      end

    end

    resources :lanes2 do
      collection do
        get :planner
        get :new_planner
        get :apply_filter
        get :weight_volume_details        
        get :fetch_appointment_slots
      end
      match :update_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :rearrange_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_stop_sequence, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :schedule, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_schedule, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_schedule, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :create_cluster_plans, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :update_cluster_plans, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_lane_origin, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_lane_destination, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :add_truck_transit_time_form, :on => :member, via: [:get]
      match :add_truck_transit_time, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_truck_transit_time, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :fetch_service_option_list, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :lane_service_providers, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :add_service_provider, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :delete_lane_service_provider, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_lane_service_provider, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_lane_service_provider, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :create_lane_service_provider, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :auto_plan_trip, on: :member, via: [:get, :put, :post, :patch, :delete]

      member do
        get :stop_sequence
        get :audits
        get :events
        get :active_manifests
        get :auto_plan_active_manifests_list
        get :add_stops_for_lane
        get :planner_content
        get :new_planner_content
        put :update_stop
        get :schedule_index
      end
    end

    resources :gps_devices

    resources :provided_services do
      member do
        get :edit_options
        get :edit_calendar
        get :product_list
        get :add_products
        get :remove_products
        post :update_calendar
        post :update_products
        get :service_list_for_disable
        get :disable_service
        get :enable_service
      end
    end

    resources :invoice_reference_ranges, :except => [:show]
    resources :customer_note_ranges, :except => [:show]
    resources :vendor_note_ranges, :except => [:show]
  end

  resources :custom_templates, :only => [:show, :create, :index, :new,  :edit, :update,:destroy] do
    match :update_template_sub_types,  :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :update_companies_names, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :fuel_locations, :only => [:show, :create, :index, :new,  :edit, :update,:destroy] do
  end

  resources :additional_ref_configs, only: [:create, :index, :new, :edit, :update, :destroy] do
    match :update_companies_names, :on => :collection, via: [:get]
  end

  resources :tags, only: [:create, :index, :new, :edit, :update, :destroy] do
  end

  resources :tag_relationships, only: [] do
    match :tag, on: :collection, via:[:put]
    match :untag, on: :collection, via:[:put]
  end

  resources :additional_refs, only: [] do
    match :edit_ref, on: :collection, via: [:get]
    match :update_ref, on: :collection, via: [:post]
  end

  resources :custom_privileges, :only => [:index, :new, :destroy, :create]

  resources :import_translations do 
    match :add_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do 
      get :new_detail
      get :edit_detail
    end
  end

  resources :category_codes do
    match :update_references, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :partners,  :controller => "partners/partners" do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :create2, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :create_new_company, :on => :collection, via: [:get, :put, :post, :patch,:delete]
    match :create_new_branch, :on => :collection, via: [:get, :put, :post, :patch,:delete]
    match :create_with_service, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :transporters, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :subscribed_vendors, :on => :collection, via: [:get]
    match :subscribe_vendor_form, :on => :collection, via: [:get]
    match :subscribe_vendor, :on => :collection, via: [:post]
    match :unsubscribe_vendor_form, :on => :collection, via: [:get]
    match :unsubscribe_vendor, :on => :collection, via: [:post]
    match :subscribed_customers, :on => :collection, via: [:get]
    match :add_customer_to_branch_form, :on => :collection, via: [:get]
    match :add_customer_to_branch, :on => :collection, via: [:post]
    collection do
      get :ajax_new
      get :ajax_new_with_service
      get :subscribed_vehicle_types
      get :create_product_item
      get :advanced_search
      get :execute_advanced_search
      get :get_company_details
      get :get_facility_details
    end
    post :update_subscribed_truck_categories
    post :update_product_item
    match :update_primary_vendor, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :add_primary_vendor
    end
    resources :invoice_facility_groups, :controller => "partners/invoice_facility_groups", :except => [:index, :show]
    resources :facilities, :controller => "partners/facilities", :except => [:index] do
      member do
        get :ajax_edit
      end

      resources :users,  :controller => "partners/users" do
        resources :subscribed_facilities, :controller => "partners/subscribed_facilities", :only => [:new, :create, :destroy]
      end

      resources :subscribed_users, :controller => "partners/subscribed_users"
    end
  end

  resources :facilities do
    member do
      get :edit_calendar
      get :lanes
      post :update_calendar
      post :update_pickup_and_delivery_calendar
      get :customer_gst_number_for_facility
    end
    collection do
      get :search
      get :dashboard
    end
    resources :customer_note_ranges, :except => [:show]
    resources :vendor_note_ranges, :except => [:show]
    resources :invoice_reference_ranges, :except => [:show]
  end
  resources :lr_ranges, :except => [:show] do
    member do
      get :disable_or_enable
      get :audits
    end
    collection do
      get :number_exist_in_the_range
    end
  end
  resources :manifest_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :pickup_request_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :invoice_reference_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :customer_code_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :vendor_code_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :customer_note_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :vendor_note_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :custom_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
  end
  resources :seal_ranges, :except => [:show] do
    member do
      get :disable_or_enable
    end
    collection do
      get :number_exist_in_the_range
    end
  end

  resources :conditions, only: [:create, :new, :edit, :destroy] do
     member do
      post :update
    end
  end

  resources :task_rules, only: [:create, :new, :edit, :destroy] do
    match :get_hold_types, :on => :collection, via: [:get]
    match :get_task_types, :on => :collection, via: [:get]
    match :get_facility_types, :on => :collection, via: [:get]
    member do
      post :update
    end
  end
 


  match '/lr_ranges/fetch_provided_service' => 'lr_ranges#fetch_provided_service', :as => :fetch_provided_service_for_lr_range, via: [:get, :put, :post, :patch, :delete]
  match '/lr_ranges/generate_utilization_report' => 'lr_ranges#generate_utilization_report', :as => :generate_utilization_report_for_lr_range, via: [:get, :put, :post, :patch, :delete]
  match '/lr_ranges/generate_utilization_report_form' => 'lr_ranges#generate_utilization_report_form', :as => :generate_utilization_report_for_lr_range_form, via: [:get, :put, :post, :patch, :delete]
  match '/seal_ranges/generate_utilization_report_form' => 'seal_ranges#generate_utilization_report_form', :as => :generate_utilization_report_for_seal_range_form, via: [:get, :put, :post, :patch, :delete]
  match '/seal_ranges/generate_utilization_report' => 'seal_ranges#generate_utilization_report', :as => :generate_utilization_report_for_seal_range, via: [:get, :put, :post, :patch, :delete]

  resources :manifest_ranges, :except => [:show]
  resources :customer_code_ranges, :except => [:show]
  resources :vendor_code_ranges, :except => [:show]
  resources :customer_note_ranges, :except => [:show]
  resources :vendor_note_ranges, :except => [:show]
  resources :locations
  resources :zones, :only => [:index, :new, :create, :destroy]
  resources :location_size_codes, :except => [:show]
  resources :monthly_targets, :except => [:show]
  resources :putaway_preferences

  resources :requests do
    match :cancel, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :cancel_form
    end
  end
  resources :rfp_headers do
    collection do
      get :requested
      get :received
      get :search
      get :search_received
    end
    member do
      get :full
      post :full_save
      put :close
      get :service_providers
      get :lanes
      get :respondable_requests
      get :email_reminders_form
      post :email_reminders
      get :add_service_provider_form
      put :add_service_provider
    end
  end
  resources :proposal_requests do
    match :initiated_bookings, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :initiated_bookings_search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :search_respondable, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :close_popup, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :bookings, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :respondable_requests
      get :initiated_requests
    end
    match :set_distance, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_sms_to_sp, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :done, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_content, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_email, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_contents, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :edit_contents
      get :by_email
      get :reprocure
      get :sp_sms_form
      put :send_requests
    end
    resources :audits, :only => [:index]
    resources :responses do
      match :compare, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :create_refined_response, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :reject_booked_responses, :on => :member, :via => :put
      collection do
        get :refine
        post :multi_freight_charge_entry
      end
      match :process_booking_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :confirm_booking, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :done, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :book, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :reject, :on => :member, :via => :put
      match :decline, :on => :member, :via => :put
      match :send_after_review, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :add_service_provider, :on => :collection, :via => :post
    end
  end

  resources :market_vehicle_auths do
    collection do
      get :index
      get :dashboard
      get :approved
      get :requested
      get :rejected
      get :canceled
      get :approve_form
      get :reject_form
      post :approve_or_reject
      put :cancel
      get :search
    end

    member do
      get :new
      post :create
      get :edit
      post :update
    end

  end

  resources :saved_searches, :only => [:new, :create, :destroy] do
    member do
      get :search_count
    end
  end
  resources :saved_reports do
    match :update_report, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    member do
      get :edit_send_to
      get :statistics
      get :company_report
      put :update_send_to
      delete :destroy_report
      get :company_scheduled_metabase_report
      get :enable_or_disable_scheduled_metabase_report
      get :show_metabase_schedule_report
      get :edit_metabase_schedule_report
      put :update_metabase_schedule_report
      delete :delete_metabase_schedule_report
      put :execute_advanced_report
    end
  end

  resources :events, :only => [:new, :create] do
    member do
      get :notification_audits
      get :get_event_facilities
    end
  end

  resources :attachments, :except => [:show, :index] do
    collection do
      get :sp_new
      match :sp_create, via: [:get, :put, :post, :patch, :delete]
      get :verify_attachment
    end

  get 'attachment_events/:id', to: 'attachments#fetch_attachment_event',  as: 'attachment_events'

    member do
      get :modify_verification_status
      get :view_verification_status
    end
  end
  resources :file_uploads, :only => [:new, :create, :index] do
    match :translation_templates, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :event_details, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    member do
      get :get_all_events
    end
  end

  resources :users do
    collection do
      post :sp_register
      get :forgot_password
      get :reset_expired_password
      post :reset_password_by_email
      post :reset_password_by_mobile_number
      get :registration_form
      get :sp_registration_form
      post :register
      get :event_details
    end
    match :update_subscriptions, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_tasks_subscriptions, :on => :member    , via: [:get, :put, :post, :patch, :delete]
    match :update_groups_subscriptions, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_tags_subscriptions, :on => :member, via: [:put, :post]
    member do
      get :edit_subscriptions
      get :edit_tasks_subscriptions
      get :create_linked_user
      get :edit_linked_users
      put :update_linked_users
      put :delete_linked_user
      get :fetch_linkable_users
      get :fetch_linkable_companies
      get :fetch_privileges_and_facilities
      get :edit_groups_subscriptions
      get :edit_tags_subscriptions
      get :profile
      get :audits
      put :change_password
      patch :change_password
      put :change_expired_password
      put :secure_change_password
    end
  end

  resources :deps_incidents, :only => [:dashboard, :show] do
    collection do 
      get :dashboard
      put :request_cof
      get :assign_user
      put :update_assign_user
      get :close_deps_form
      get :get_package_labels
      put :close_deps
      get :split_deps_form
      get :search
      put :split_deps
      get :unload_deps_form
      put :unload_deps
    end
    member do 
      get :print_cof
      get :print_labels
    end
  end

  resources :pods, :only => [:index] do
      collection do
        get :branch_dashboard
        get :commercial_dashboard
        get :pod_lists
        put :close_pod
        get :show_pod_summary
        get :edit_pod
        put :update_pod
        get :record_pod
        get :record_clean_pod
        get :record_physical_pod_by_scanning
        put :add_pods_to_internal_consignment
        put :remove_pod_from_internal_consignment
        get :generate_pods_zip
      end
    end

  resources :quotes do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :bookings_search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :close_popup, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :bookings, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :dashboard, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :challans, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :complete_consignments_creation, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :booking_responses_search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :initiated_quotes
      get :new_request
      get :responses
      get :new_pickup_request
      get :update_consignment_contents
      post :create_request
      post :create_pickup_request
      get :fetch_shipper_vehicle_types
      get :fetch_shipper_facilities
      get :booked_responses
    end
    match :set_distance, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_sms_to_sp, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_email_to_sh, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :confirm, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_content, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_email, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_contents, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :addons, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_payment_mode, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_reference_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_shipper_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_service_option, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignor_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignee_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_ready_for_pickup_date, on: :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :consolidation
      get :show_attached_doc
      get :edit_contents
      get :consolidate
      get :reject_booked_response
      get :by_email
      get :edit_ready_for_pickup_date
      get :print
      post :reject_booked_response_post
      get :reassign_service_provider
      get :reprocure
      post :assign_new_service_provider
      get :sp_sms_form
      get :sh_email_form
      get :event_log
      get :edit_payment_mode
      get :edit_reference_number
      get :complete_consignments_creation_form
      get :edit_shipper_detail
      get :edit_service_option
      get :edit_consignor_detail
      get :edit_consignee_detail
    end
    resources :audits, :only => [:index]
    resources :responses do
      match :compare, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :create_refined_response, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :save, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      match :response_new_show, :on => :member, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :refine
        get :procurement_request_multiple_vendor
      end
      match :process_booking_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :confirm_booking, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :done, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :book, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :print, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :direct_book, :on => :member, via: [:get, :put, :post, :patch, :delete]
    end

    resources :lrs do
      match :event_update, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        get :assign_vehicle
        post :update_vehicle
        get :record_event
        get :new_lrs
        post :create_lrs
      end
      match :pod_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :doc_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :pickup_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
      member do
        get :attach_doc
        get :record_pickup
        get :record_pod
        get :cancel_draft_lr
      end
    end
  end

  resources :pickup_requests, :only => [:new, :create, :show] do
    match :procure, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :cancel, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_reference_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :cancel_form
      get :edit_reference_number
      get :show_comparison_of_charges
    end
    collection do
      get :load_shipper_details
    end
  end

  resources :cities, :except => [:destroy] do
    match :city_aliases, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :new_alias, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :add_alias, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :edit_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :update_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_alias, on: :member, via: [:get, :put, :post, :patch, :delete]
    
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :home
    end
  end

  resources :pin_codes, :except => [:destroy]  do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :home
    end
  end

  resources :messages do
    match :task, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :remote_task_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :archived
      get :inbox_search
      get :outbox_search
      get :sent
      get :inbox
      get :outbox
    end
    member do
      get :show2
      put :remote_update
      get :reply
    end
  end

  # resources :consignments do
  #   match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  #   collection do
  #     get :compute_charge
  #     get :new_from_manifest
  #     get :deliveries
  #     post :create_from_manifest
  #     get :refresh_permits_list
  #     get :refresh_consignee_facilities_list
  #     get :refresh_consignor_facilities_list
  #     get :fetch_facility_data
  #     get :fetch_special_services
  #     get :refresh_vehicles_list
  #     get :bulk_record_delivery_criteria
  #     get :bulk_record_delivery_values
  #     post :bulk_record_delivery
  #     get :bulk_add_invoice_criteria
  #     get :bulk_add_invoice_values
  #     post :bulk_add_invoice
  #     get :bulk_record_transit_update_criteria
  #     get :bulk_record_transit_update_values
  #     post :bulk_record_transit_update
  #     get :record_pod_event_by_scanning

  #     get :bulk_add_consignment_criteria
  #     get :bulk_add_consignment_values
  #     post :bulk_add_consignment
  #   end
  #   match :edit_products_in_confirm, :on=> :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_products_in_confirm, :on=> :member, via: [:get, :put, :post, :patch, :delete]
  #   match :delete_barcoded_item, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :delivery_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :service_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :event_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_eta, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :delete_content, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :doc_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   # match :pickup_update2, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :invoice_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :cancel, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :pickup_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :challan_based_delivery_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :pickup_attempt, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :pick_details_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :create_facility_pair, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_barcoded_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :unpick, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_edited_consignment, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :confirm_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :confirm_lr_new, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :new_additional_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :create_additional_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :move_delivery_orders, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :invoice_update_in_ci, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_shipper, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :close, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :return_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :confirm_split_lr,:on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :confirm_remove_dos,:on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :split, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :request_rto, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :edit_delivery_or_dispatch_date, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_delivery_or_dispatch_date, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :edit_delay_reason, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_delay_reason, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :remove_last_mile_child_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :edit_lr_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :edit_notes, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_notes, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :update_lr_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :map, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :email, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   match :email_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
  #   member do
  #     get :print_picklist
  #     get :edit_eta
  #     get :attach_doc
  #     #get :record_pickup2
  #     get :edit_invoice
  #     get :print
  #     get :print_labels
  #     get :record_pickup
  #     get :record_pick_details
  #     get :new_facility_pair
  #     get :edit_barcoded_items
  #     get :cancel_form
  #     get :record_delivery
  #     get :challan_based_record_delivery
  #     get :edit_service
  #     get :edit_shipper
  #     get :record_event
  #     get :edit_pickup
  #     put :update_pickup
  #     get :edit_hold_status
  #     put :update_hold_status
  #     get :edit_secondary_service_provider
  #     put :update_secondary_service_provider
  #     get :update_service_lane
  #     get :dispatch_form
  #     get :cancel_secondary_form
  #     post :cancel_secondary
  #     get :edit_delivered_consignment
  #     get :record_location
  #     put :update_recorded_location
  #     get :confirm_lr_form
  #     get :confirm_lr_form_new
  #     get :fetch_ba_list
  #     get :fetch_ba_list_new
  #     get :last_five_events
  #     get :get_all_events
  #     get :draft_lr_details
  #     get :split_lrs
  #     get :remove_dos
  #     get :close_form
  #     get :record_return
  #     get :split_form
  #     get :consolidate_split_lr_form
  #     get :request_rto_form
  #     get :edit_delivery_appointment
  #     put :update_delivery_appointment
  #     get :master_to_pay_info
  #     get :cod_payment_form
  #     put :cod_payment
  #   end
  # end

  resources :consignments do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :eway_bill_required_on_lr_creation
      get :compute_charge
      get :new_from_manifest
      get :deliveries
      post :create_from_manifest
      get :refresh_permits_list
      get :refresh_consignee_facilities_list
      get :refresh_consignor_facilities_list
      get :fetch_facility_data
      get :fetch_special_services
      get :fetch_appointment_slots
      get :refresh_vehicles_list
      get :bulk_record_delivery_criteria
      get :bulk_record_delivery_values
      post :bulk_record_delivery
      get :bulk_add_invoice_criteria
      get :bulk_add_invoice_values
      post :bulk_add_invoice
      get :bulk_record_transit_update_criteria
      get :bulk_record_transit_update_values
      post :bulk_record_transit_update
      get :record_pod_event_by_scanning
      get :update_consignment_contents
      get :refresh_service_list
      get :bulk_add_consignment_criteria
      get :bulk_add_consignment_values
      post :bulk_add_consignment
      get :generic_customer_list
      get :get_consumer_address_type
      get :rate_inquiry_form
      post :rate_inquiry
      post :validate_customer
      get  :buy_side_rate_inquiry_form
      post :buy_side_rate_inquiry
      post :validate_vendor
      get  :add_consignment_contents
      get  :fetch_transit_time_of_service_form
      get  :transit_time_of_service
      get  :get_reason_codes
    end
    match :exempt_eway_bill_process, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :submit_exemption, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :consignment_invoice_exempt_eway_bill, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_exemption_for_eway_bill, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :consignment_invoice_undo_exempt_eway_bill, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :undo_exempt_eway_bill, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_consignor_details, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignor_details, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_consignee_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignee_detail, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_products_in_confirm, :on=> :member, via: [:get, :put, :post, :patch, :delete]
    match :update_products_in_confirm, :on=> :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_barcoded_item, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_package_item, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_all_package_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delivery_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :service_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :event_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_eta, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :delete_content, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :doc_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    # match :pickup_update2, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :invoice_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :cancel, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :pickup_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :challan_based_delivery_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :pickup_attempt, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :pick_details_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_facility_pair, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_barcoded_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :add_package_item, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :get_package_label_print_layout, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_package_item, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :add_multiple_package_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_multiple_package_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :unpick, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_edited_consignment, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :confirm_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :confirm_lr_new, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :new_additional_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :create_additional_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :move_delivery_orders, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :invoice_update_in_ci, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :do_number_update_in_ci, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_shipper, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignment_type, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :close, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :return_update, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :confirm_split_lr,:on => :member, via: [:get, :put, :post, :patch, :delete]
    match :confirm_remove_dos,:on => :member, via: [:get, :put, :post, :patch, :delete]
    match :split, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :consolidate, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :consolidate_draft_lrs, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :request_rto, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_delivery_or_dispatch_date, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_delivery_or_dispatch_date, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_delay_reason, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_delay_reason, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :remove_last_mile_child_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_lr_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_lr_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_notes, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_notes, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_tracking_mobile_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_tracking_mobile_number, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :map, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :edit_consignment_description, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignment_description, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :nullify_master_package_labels_for_all_package_items, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :remove_cod_form, :on => :member, via: [:get, :put]
    match :remove_cod, :on => :member, via: [:get, :put]
    match :feedback_details, :on => :member, via: [:get]
    match :edit_branch_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_branch, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :print_labels, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_consignment_risk_at, :on => :member, via: [:get, :put, :post, :patch, :delete]
    
    member do
      get  :deps_incident_form
      post :deps_incident
      get :trigger_eway_bill_validation
      get :trigger_eway_bill_for_single_ci
      get :refresh_ewb_ownership
      get :print_picklist
      get :print_pods
      get :edit_eta
      get :attach_doc
      #get :record_pickup2
      get :edit_invoice
      get :edit_ewaybill
      get :edit_do_number
      get :print
      post :print_partial_package_labels
      get :record_pickup
      get :record_pick_details
      get :new_facility_pair
      get :edit_barcoded_items
      get :get_package_items
      get :get_internal_consignment_pods
      get :get_deps_incidents
      get :add_pods
      get :cancel_form
      get :vehicle_left
      get :update_google_distance
      get :record_delivery
      get :challan_based_record_delivery
      get :edit_service
      get :edit_shipper
      get :edit_consignment_type
      get :edit_consignment_risk_at
      get :record_event
      get :edit_pickup
      put :update_pickup
      get :edit_hold_status
      get :remove_hold_status
      put :update_hold_status
      get :edit_secondary_service_provider
      put :update_secondary_service_provider
      get :update_service_lane
      get :dispatch_form
      get :cancel_secondary_form
      post :cancel_secondary
      get :edit_delivered_consignment
      get :record_location
      put :update_recorded_location
      get :confirm_lr_form
      get :confirm_lr_form_new
      get :fetch_ba_list
      get :fetch_ba_list_new
      get :last_five_events
      get :get_all_events
      get :transaction_messages
      get :draft_lr_details
      get :split_lrs
      get :remove_dos
      get :close_form
      get :record_return
      get :split_form
      get :request_rto_form
      get :edit_delivery_appointment
      put :update_delivery_appointment
      get :master_to_pay_info
      get :cod_payment_form
      put :cod_payment
      get :add_vehicle_details
      put :update_vehicle_details
      get :edit_payment_mode
      put :update_payment_mode
      get :print_master_package_labels
      get :consolidate_draft_lr_form
      get :consolidate_split_lr_form
      get :weight_volume_details_for_lr
      get :ugc_notice_print
    end
  end

  #match '/generate_package_labels' => 'ui_consignments#package_labels', :as => :generate_package_labels, :via => [:get, :post]
  match '/generate_package_labels' => 'consignments#package_labels', :as => :generate_package_labels, :via => [:get, :post]
  match 'attachment_events/:id' => 'attachments#fetch_attachment_event',  as: 'attachment_events', via: [:get]

  resources :manifests, :except => [:destroy] do
    collection do
      get :challan_search
      get :challans
      get :list_challan_search
      get :list_challans
      get :search
      get :list_challan_search
      get :list_challans
      get :get_manifest_service_option
      get :get_dock_list
      get :vehicle_orders
      get :weight_volume_details
      match 'load_truck_lists_for_lane', via: [:get, :put, :post, :patch, :delete]
    end
    match :remove_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :vhc, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :procure, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :route_plan, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :skip_stops, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :cancel, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :sort, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :add_lrs, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :schedule, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :remove_lrs, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :record_dock_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :record_dock, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_trip_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_trip_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_submanifest_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_submanifest_lrs, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :generate_last_mile_transport_order, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :add_lrs_after_dispatch, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :send_push_notification_to_android_app, :on => :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :load_packages
      get :unload_packages
      get :lrs
      get :add_multiple_lrs_by_numbers_form
      post :add_multiple_lrs_by_numbers
      get :from_remove_lrs
      get :vhc_detail
      get :picklist_print
      get :product_details_print
      get :trip_print
      get :form_19_print
      get :fetch_ba_list
      get :draft_lrs
      get :get_deps_incidents
      get :get_temp_deps_summary
      match :confirm_draft_lrs, via: [:get, :put, :post, :patch, :delete]
      match :google_trip_distance, via: [:get, :put, :post, :patch, :delete]
      match :vehicle_track, via: [:get, :put, :post, :patch, :delete]
      get :manifest_print
      get :loading_sheet_print
      get :unloading_sheet_print
      get :unload_summary_print
      get :lrs_label_print
      get :crossdock_print
      get :eway_bills_details_print
      post :dispatch_update
      get :unload
      get :unloadable_consignments_list
      get :overridable_consignments_list
      get :original_unload_facilities
      get :dispatch_form
      get :map
      get :route_map
      post :unload_lrs
      get :packages
      get :force_unload
      post :force_unload_lrs
      get :change_destination_facility
      post :change_lr_destination_facility
      get :update_manifest
      get :fetch_summary_data
      get :force_lr
      get :force_add_lr
      get :old_lr_sort
      get :lr_sort
      post :record_lr_scanning
      get :close_trip_manual
      post :save_close_trip_manual
      get :confirm_before_dispatch
      get :un_confirm_before_dispatch
      get :rec_delivery
      match 'new_manifest_stop', via: [:get, :put, :post, :patch, :delete]
      match 'create_manifest_stop', via: [:get, :put, :post, :patch, :delete]
      match 'delete_manifest_stop', via: [:get, :put, :post, :patch, :delete]
      get :edit_trip_type
      get :edit_eta
      match :update_eta, via: [:get, :put, :post, :patch, :delete]
      get 'edit_payment_mode'
      match 'update_payment_mode', via: [:get, :put, :post, :patch, :delete]
      get :manual_lr_number_entry
      match 'new_stops_to_trip', via: [:get, :put, :post, :patch, :delete]
      match 'add_stops_to_trip', via: [:get, :put, :post, :patch, :delete]
      get :create_challan_for_transloading_trip
      get :new_transloading_trip_form
      get :show_all_sub_manifests
      match 'create_transloading_trip', via: [:get, :put, :post, :patch, :delete]
      get :reload_unloaded_lr
      match 'reload_unloaded_lr_into_same_trip', via: [:get, :put, :post, :patch, :delete]
      get :direct_delivery_form
      get :mark_as_direct_delivery
      get :cancel_direct_delivery
      get :lrs_list_to_add_after_dispatch
      get :edit_notification_message
      get :get_all_events
    end
  end

  resources :payments do
    match :dashboard, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :charges, :only => [:index, :destroy] do
   match :multi_edit, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :multi_update, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :recompute, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :reallocate_costs, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :multi_show, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :new_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :update_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   #match :delete_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :deactivate_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :cancel_paid_payment, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :print_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :update_chargeable_transport_order_extension, on: :collection, via: [:get, :put, :post, :patch, :delete]
   match :show_advance_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :show_advance_paid_entry, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :refresh_pg_payment, on: :collection, via: [:get]
   match :mark_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :mark_as_paid, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :edit_advance_paid_entry, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :update_advance_paid_entry, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :advance_paid_entry_form, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :get_details_of_transport_orders, :on=> :collection, via:[:get, :put, :post, :patch, :delete]
   match :get_valid_uoms_for_charge_type, :on=> :collection, via:[:get, :put, :post, :patch, :delete]
   match :get_payment_mode_info, :on=> :collection, via:[:get, :put, :post, :patch, :delete]
   match :get_appropriate_vendor_list, :on=> :collection, via:[:get]
   match :show_rule_on_charge, on: :collection, via: [:get]
   match :additional_charge, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :add_new_charge, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :edit_tan_no, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :update_tan_no, :on => :member, via: [:get, :put, :post, :patch, :delete]
  end

  resources :invoices do
   match :export, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :request_export_file, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :export_file, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :print, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :prepare, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :approve, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :reject_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :reject, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :edit_invoice_charge, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :update_invoice_charge, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :new_invoice_charge, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :create_invoice_charge, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :close, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :cancel,:on => :member, via: [:get, :put, :post, :patch, :delete]
   match :cancel_form, :on => :member, via: [:get, :put, :post, :delete]
   match :move_consignments, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :revise, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :recompute_tax, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :request_pods_zip, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :email, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :email_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :submit, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :post_e_invoice, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :cancel_e_invoice, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :unpublish_to_customer, :on => :member, via: [:get, :put, :post, :patch, :delete] 
   match :unpublish_to_vendor, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :add_consignments, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :add_tos_credit_or_debit_note, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :create_bill_credit_or_debit_note, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :create_bill_against_invoice, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :update_charges_sso_credit_or_debit_note, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :delete_to_from_credit_or_debit_note, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :add_service_orders, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :inspect_to_add_invoice, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :inspect_to_add_so_to_invoice, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :inspect_to_add_tos_credit_or_debit_note, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :edit_invoice_service, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :generate_invoice_reference, :on => :member, via: [:get, :put, :post, :patch, :delete]
   match :generate_vendor_invoice_reference, :on => :member, via: [:get, :put, :post, :patch, :delete]
   get :edit_invoice_print_layout, on: :member
   get :show_pending_revisions, :on => :member
   get :show_pods, :on=> :member
   get :mark_as_short_term_credit_form, :on=> :member
   put :mark_as_short_term_credit, :on => :member
   get :sign     , :on=> :member
   get :get_all_events, :on=> :member
   get :get_invoice_print_layout, :on=> :member
    collection do
      get :manage_invoices
      get :fetch_invoices
      get :credit_or_debit_notes
      get :search
      get :create_invoice
      get :new_equivalent_invoice
      put :create_equivalent_invoice
      get :add_lr_to_invoice
      get :customer_book_closure_details
      get :update_customer_book_closure_date
      get :new_credit_or_debit_note
      put :create_credit_debit_note_invoice  
      get :new_cr_or_deb_against_invoice_form
      put :create_cr_or_deb_against_invoice       
      get :add_tos_to_credit_or_debit_note
      get :get_charges_for_credit_or_debit_note
      get :update_reasoncodes
    end
  end
  
  resources :reconciliations do
    match :check_for_close, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :close, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :recompute, :on => :member, via: [:get, :put, :post, :patch, :delete]
  end
  resources :reconcile_details do
    match :edit_reconcilable, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_reconcilable, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :reconciliation_charge_details, :on => :member, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :bulk_resolve_form
      put :bulk_resolve_update
      get :refreshed_reconcile_details
      put :reprocess_errored_reconcile_details
    end
  end

  resources :reprocessable_api_requests,  only: [:index, :show] do
  end

  resources :gates do
    member do
      # post :create
    end
    collection do
      
    end
  end

  resources :async_requests,  only: [] do
    collection do
      get :pods_zip_async_request_form
      get :pods_zip_async_requests_index
      get :bulk_recompute_rate_async_requests_index
      get :bulk_recompute_rate_async_request_show
    end
    member do
      get :pods_zip_async_request_show
    end
  end

  resources :procurements, :only => [:index, :edit, :update] do
    match :reprocure, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :new_ba_add, on: :member, via: [:get]
    match :create_ba_add, on: :member, via: [:post]
    resources :challans, :except => [:destroy, :edit, :update, :index] do
      match :list_lrs, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :create_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :create_trip_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :add_lr_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :add_lr, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :print, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :trip_details, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_gps_id, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_gps_id, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :schedule, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :fetch_attached_vehicles, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :attach_to_attached_vehicle, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_ba, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_ba, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_vehicle, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_vehicle, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :check_consent, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_payment_mode, :on=> :member, via: [:get, :put, :post, :patch, :delete]
      match :update_payment_mode, :on => :member, via: [:get, :put, :post, :patch, :delete]
      match :edit_pan_number, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :update_pan_number, on: :member, via: [:get, :put, :post, :patch, :delete]
      resources :phone_geolocations, :except => [:index, :show, :edit, :update, :new, :create, :destroy] do
        match :show_phone, :on => :collection, via: [:get, :put, :post, :patch, :delete]
      end
    end
  end

  resources :challans, :only => [] do
    match :modify_avo, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :update_avo, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :search_avo, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email_form, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :email, :on => :member, via: [:get, :put, :post, :patch, :delete]

  end

  resources :vehicle_orders do
    get :show_vo_dispatch_form, :on => :member
  end

  match 'new_challan_now' => 'challans#new_challan_now', :as => :new_challan_now, via: [:get, :put, :post, :patch, :delete]
  match 'create_challan_now' => 'challans#create_challan_now', :as => :create_challan_now, via: [:get, :put, :post, :patch, :delete]
  match 'fetch_ba_truck_category_list' => 'challans#fetch_ba_truck_category_list', :as => :fetch_ba_truck_category_list, via: [:get, :put, :post, :patch, :delete]
  match 'service_provider_is_broker' => 'challans#service_provider_is_broker', :as => :service_provider_is_broker, via: [:get]
  match 'validate_truck_category' => 'challans#validate_truck_category', :as => :validate_truck_category, via: [:get,:post]
  match 'gst_percentage' => 'invoices#gst_percentage', :as => :gst_percentage, via: [:get,:post]
  match 'change_billing_level_form' => 'charges#change_billing_level_form', :as => :change_billing_level_form, via: [:get,:post]
  match 'change_billing_level' => 'charges#change_billing_level', :as => :change_billing_level, via: [:get,:post,:put]
  match 'dispatch_form' => 'challans#dispatch_form', :as => :dispatch_form, via: [:get]
  match 'dispatch_update' => 'challans#dispatch_update', :as => :dispatch_update, via: [:post]
  match 'record_pickup_form' => 'challans#record_pickup_form', :as => :record_pickup_form, via: [:get]
  match 'record_pickup_update' => 'challans#record_pickup_update', :as => :record_pickup_update, via: [:put, :post]
  match 'edit_invoice' => 'challans#edit_invoice', :as => :edit_invoice_challan, via: [:get]
  match 'update_invoice' => 'challans#update_invoice', :as => :update_invoice, via: [:put, :post]
  # match 'generic_customer_list'  => 'companies#generic_customer_list',as => :generic_customer_list, via: [:get, :put, :post, :patch, :delete]

  resources :shipper_procurements do
    member do
      get :consignments
    end
  end

  resources :weights do
    match :update_facilities, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :update_weight, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :update_transport_orders, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :record
    end
  end

  resources :notification_subscriptions, :only => [] do
    collection do
      get :multi_edit
      #get :update_subscription_table
      post :multi_update
      post :add_new_charge
    end
  end

  resources :vehicle_availabilities do
    match :search, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    match :update_status, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :checkin_form, :checkin, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :gate_pass_print, :on => :member, via: [:get, :put, :post, :patch, :delete]
    match :cancel_vehicle, :on => :member, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :new_check_in_form
    end
  end
  resources :vehicles do
    member do
      get :blacklist
      put :blacklist
      get :get_all_events
      get :details
    end
    collection do
      get :search
    end
  end
  # resources :fuel_charges do
  #   match :create_code_for_fuel_location, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  #   collection do
  #     get :search
  #     get :new_code_for_fuel_location
  #   end
  # end
  resources :fuel_charges do
    collection do
      get :search
      get :revision_contracts
      get :revise_contract
      get :reject_revision
      put :update_revision
    end
  end
  resources :attached_vehicles do
    collection do
      get :fetch_contracts
      get :search
    end
    member do
      get :update_invoice_number
      get :recompute_form
      post :recompute
      get :dynamic_vehicles
    end
    match '/vehicle_orders' => 'attached_vehicles#vehicle_orders', :via => :get
  end
  resources :attached_vehicle_replacements
  resources :attached_vehicle_orders do
    member do
      get :carried_transport_orders
    end
  end

  resources :inventories, :only => [:index] do
    collection do
      post :adjust_update
      get :search
      get :adjust
    end
    member do
      get :adjust
      get :audits
      post :move_update
      get :move
    end
  end

  resources :vehicle_requests, :only => [:new, :create]
  resources :reusable_packages
  resources :activity_slas do
    collection do
      get :next_activities_list
    end
  end

  ###########Kuber Phase2
  match '/integration/facilities/listing_facilities' => 'integration/facilities#listing_facilities', :as => :listing_facilities_integration_facilities, :via => [:get]
  match '/integration/products/listing_product' => 'integration/products#listing_product', as: :listing_product_integration_products, via: [:get]
  ###############
  match "*all" => "integration/integrations#cors_preflight_check", :constraints => { :method => "OPTIONS" }, via: [:get, :put, :post, :patch, :delete]
  match '/integration/pickup_requests/create' => 'integration/pickup_requests#create', :as => :create_integration_pickup_requests, :via => [:post]
  match '/integration/requests/create' => 'integration/requests#create', :as => :create_integration_requests, :via => [:post]
  match '/integration/facilities/create' => 'integration/facilities#create', :as => :create_integration_facilities, :via => [:post]
  match '/integration/facilities/:id/update' => 'integration/facilities#update', :as => :update_integration_facilities, :via => [:post]
  match '/integration/facilities/manage' => 'integration/facilities#manage', :as => :manage_integration_facilities, :via => [:post]
  match '/integration/companies/manage' => 'integration/companies#manage', :as => :manage_integration_companies, :via => [:post]
  match '/integration/companies/partners_list' => 'integration/companies#partners_list', :as => :partners_list_integration_companies, :via => [:get, :post]     , defaults: { format: :json }
  match '/integration/companies/create' => 'integration/companies#create', :as => :create_integration_companies, :via => [:post]
  match '/integration/products/manage' => 'integration/products#manage', :as => :manage_integration_products, :via => [:post]
  match '/integration/products/create' => 'integration/products#manage', :as => :create_integration_products, :via => [:post]
  match '/integration/inventories/move' => 'integration/inventories#move', :as => :move_integration_inventories_move, :via => [:post]
  match '/integration/inventories/adjust' => 'integration/inventories#adjust', :as => :move_integration_inventories_adjust, :via => [:post]
  match '/integration/inventories/list' => 'integration/inventories#list', :as => :list_integration_inventories, :via => [:get, :post]
  match '/integration/users/login' => 'integration/users#login', :as => :login_integration_users, :via => [:post]
  match '/integration/users/:id/change_password' => 'integration/users#change_password', :as => :change_password_integration_users, :via => [:post]
  match '/integration/users/reset_password_by_email' => 'integration/users#reset_password_by_email', :as => :reset_password_by_email_integration_users, :via => [:post]
  match '/integration/users/reset_password' => 'integration/users#reset_password', :as => :reset_password_users, :via => [:post]
  match '/integration/users/user_details' => 'integration/users#user_details', :as => :user_details, :via => [:get, :post]
  match '/integration/consignments/create' => 'integration/consignments#create', :as => :create_integration_consignments, :via => [:post]
  match '/integration/consignments/cancel' => 'integration/consignments#cancel', :as => :cancel_integration_consignments, :via => [:post]
  match '/integration/inventories/status' => 'integration/inventories#status', :as => :status_integration_inventories, :via => [:get, :post]
  match '/integration/consignments/attach' => 'integration/consignments#attach', :as => :attach_integration_consignments, :via => [:post]
  match '/integration/consignments/deliver' => 'integration/consignments#deliver', :as => :deliver_integration_consignments, :via => [:post]
  match '/integration/requests/attach' => 'integration/requests#attach', :as => :attach_integration_requests, :via => [:post]
  match '/integration/otps/request_otp' => 'integration/otps#request_otp', :as => :request_otp_integration_otps, :via => [:get]
  match '/integration/otps/verify_otp' => 'integration/otps#verify_otp', :as => :verify_otp_integration_otps, :via => [:post]
  match '/integration/trips/for_driver' => 'integration/trips#for_driver', :as => :for_driver_integration_trips, :via => [:get]
  match '/integration/trips/:id/end_tracking' => 'integration/trips#end_tracking', :as => :end_tracking_integration_trips, :via => [:post]
  match '/integration/pods/list' => 'integration/pods#list', :as => :list_integration_pods, :via => [:get, :post]
  match '/integration/events/create' => 'integration/events#create', :as => :create_integration_events, :via => [:post]
  match '/integration/trips/find_all_active_trips_for_driver' => 'integration/trips#find_all_active_trips_for_driver', :as => :find_all_active_trips_for_driver, :via => [:get]
  match '/integration/status' => 'integration/status#index', :as => :integration_statuses, :via => [:get, :post, :put, :patch, :delete]
  match '/integration/responses/:id/record_pickup' => 'integration/responses#record_pickup', :as => :record_pickup_integration_responses, :via => [:post]
  match '/integration/additional_refs/manage' => 'integration/additional_refs#manage', :as => :manage_integration_additional_refs, :via => [:post]

  namespace :integration do
    resources :apps, only: [] do
      post :check_latest_version, on: :collection
    end
    resources :requests, :only => [] do
      collection do
        match :received, via: [:get, :put, :post, :patch, :delete]
        match :initiated, via: [:get, :put, :post, :patch, :delete]
      end
      member do
        get :detail
        post :cancel
      end
    end
    resources :cities, :only => [] do
      collection do
        match :manage, via: [:get, :put, :post, :patch, :delete]
        match :list, via: [:get, :put, :post, :patch, :delete]
        match :get_city_state_for_pin_code, via: [:get, :post]
      end
    end
    resources :products, :only => [] do
      member do
        get :detail
        post :delete
      end
    end
    resources :users, :only => [] do
      collection do
        match :get_label_print_template, via: [:get, :post]
        match :user_privileges, via: [:get, :post]

      end
      member do
        match :docket_numbers, via: [:get, :post]
        match :getODANSLRegionPincodes, via: [:get]
      end
    end
    resources :consignments, :only => [:show] do
      match :track, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
      post :assign_invoice, on: :collection
      post :hold, on: :collection
      post :release, on: :collection
      post :record_payment, on: :collection
      post :create_packages, on: :collection
      post :fetch_package_label, on: :collection
      post :fetch_packages_for_lr, on: :collection
      post :scan_and_deliver_lr, on: :collection
      member do
        get :detail
        post :deliver
        post :deliveryAttempt
        post :attach
        get :delivery_slots
        post :delivery_update_slot
        get :positions
        get :get_packages
        get :resend_otp
        post :pickup_attempt
      end
    end
    post '/consignments(/:id)/lr_dispatch', to: 'consignments#lr_dispatch'

    resources :challans, :only => [:show] do
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end

    resources :vehicles, only: [] do
      get :plan, on: :collection
    end

    resources :shipx_customers, :only => [] do
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end

    resources :invoices, :only => [] do
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
      member do
        post :published
        get  :detail
        get  :detail_bc
      end
      collection do
        post :close
      end
    end

    resources :payments, :only => [] do
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
      collection do
        post :mark
        post :record
        post :payment_modes
        post :mark_as_completed
      end
      member do
        post :callback
        get  :payment_status
      end
    end
    
    resource :supplementary_service_orders, :only => [:create] do
      collection do
        post :list
      end
    end

    resources :codes, only: [] do
      match :list, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end

    get 'trips/:id/consignments/:lr_id/detail', to: "trips#consignment_details"

    resources :trips, only: [] do
      match :find, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :create_trips, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :detail, on: :member, via: [:get, :put, :post, :patch, :delete]
      match :detail2, on: :member, via: [:get, :put, :post, :patch, :delete]
      member do
        post :confirm
        post :close
        post :dispatch_trip
        get  :metadata
        get :secondary_customer_facilities_for_shippers
        post :create_lr
      end
      resources :consignments, only:[] do
        member do
          post :pickup
          post :pickup_attempt
        end
      end
    end

    resources :rates, only: [] do
      match :find, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :revise_rate, on: :collection, via: [:put]
    end

    resources :geolocations, only: [] do
      match :track, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end

    resources :rfp_headers, only: [:create, :update] do
      resources :rfp_lanes, only: [:create], path: 'lanes'
      resources :rfp_responses, only: [:update, :index], path: 'responses'
    end

    resources :internal_orders, only: [] do
      collection do
        post :manage
      end
    end

    resources :check_list_headers, only: [] do
      match :find, on: :collection, via: [:get, :put, :post, :patch, :delete]
      match :update_response, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end
  end

  namespace :uiapi do
    resources :locations
    resources :charges, only:[] do 
      collection do
        get :recompute
        get :get_foc_reason_codes
        get :mark_foc
        get :reverse_foc
        post :update_charges_for_bill
        delete :delete_charge_for_bill
        get :get_additional_charge_types
        get :get_valid_uoms_for_charge_type
        post :add_new_charge
      end
    end
    resources :attachments, only:[:create, :destroy] do
      collection do
        get :get_document_type_list
      end
    end
    resources :subscribed_charges
    resources :facilities, only: [:show] do
      collection do
        get :get_facility_list
      end
      member do
        get :get_facility_json
        post :update_facility
      end
    end
    resources :manage_supplementary_services
    resources :supplementary_service_items do
      collection do
        get :get_service_item_units
      end
    end
    resources :supplementary_services , only: [:show, :update] do
      collection do
          get :get_supplementary_services
          post :create_available_provided_supplementary_services
          get :get_tds_percentage_list
      end
    end
    resources :reprocessable_api_requests, only: [:show, :index] do
      member do
        post :reprocess
      end
      collection do
        get :search
      end
    end
    resources :bulk_invoice_manage, only: [] do
      collection do
        post :prepare_invoices
        post :submit_invoices
        post :email_invoices
        post :close_invoices
        post :revise_invoices
      end
    end
    resources :provision_manage, only: [] do
      collection do
        post :retrigger_provisions
        post :close_provisions       
      end
    end
    resources :revision_request_headers, only: [] do
      collection do
        get :view_charge_revision
        post :update_weight_revision
      end
    end
    resources :supplementary_service_orders, only: [:show, :create, :update] do
      collection do
        get :get_pss_for_category
        get :get_customers_for_pss
        get :get_vendors_for_pss
        get :get_facilities_for_self_and_customer
        get :get_facilities_for_customer
        get :get_service_items
        get :get_service_orders
        get :get_provided_for_detail
        get :get_cancelation_reason_codes
        get :search
        get :get_percentage_unit_types
      end
      member do
        post :start
        post :end
        post :cancel
        post :execute
        post :record_events
        get  :get_provided_for_detail
        get  :get_vendor_supplementary_service_order_bill
        get  :get_customer_supplementary_service_order_bill
        get  :get_attachments
        get  :get_facility
        get  :edit_hold_status
        post :update_hold_status
        get  :get_recoverable_list
      end
    end
    resources :zonget_customer_supplementary_service_order_billes, only: [:index, :create]
    resources :location_size_codes, only: [:index]
    resources :users, only: [] do
      match :profile, on: :collection, via: [:get, :put, :post, :patch, :delete]
    end

    namespace :ct do
      resources :rosterings do
        collection do
          get :fetch_schedules
          get :summary
          post :work_allocation_submit
        end
      end
      resources :operators do
        member do
          get :filter_data
          get :fetch_data
        end
      end
      resources :tasks do
        member do
          post :create_event
          get :connect_call
          get :fetch_events
        end
      end
    end

    resources :async_requests, only: [] do
      collection do
        get  :pods_zip_async_requests_index
        post :pods_zip_request
        get  :get_shippers_or_service_providers
      end
      member do
        get :pods_zip_async_request_show
      end
    end
  end

  resources :privilege_subscriptions, :only => [] do
   match :multi_edit, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :multi_update, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :update_subscription_table, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :new_privilege_group, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :create_privilege_group, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :delete_privilege_group, :on => :collection, via: [:get, :put, :post, :patch, :delete]
   match :get_privilege_group_audits, :on => :collection, via: [:get, :put, :post, :patch, :delete]
  end
  
  resources :lanes, :only => [] do
    member do
      post :consolidate
      post :consolidate_form
      post :create_trip_form
      post :create_trip
      get :attached_vehicles_count_list
      get :procure_attached_vehicle
      get :lrs
    end
    collection do
      get :search
    end
  end

  resources :lanes2, :only => [] do
    member do
      post :consolidate
      post :consolidate_form
      post :create_trip_form
      post :create_trip
      get :attached_vehicles_count_list
      get :procure_attached_vehicle
      get :lrs
      get :all_available_or_booked_vehicles
    end
    collection do
      get :search
    end
  end

  namespace :ct do
    get :dashboard
    get :supervisor_dashboard
    get :ct_account_manager_dashboard
    get :supervisor_dashboard_v2
    get :supervisor_assignment_dashboard
    get :supervisor_operators_dashboard
    get :account_manager_operators_dashboard
    get :ct_head_dashboard
    get :ct_head_dashboard_v2
    get :operator_dashboard
    get :operator_dashboard_v2
    get :supervisor_work_allocation
    get :account_manager_work_allocation
    get :supervisor_work_reallocation
    get :account_manager_work_reallocation
    get :fetch_tasks_for_work_allocation
    get :fetch_task_by_group
    get :reports
    get :settings
    post :end_of_shift
    namespace :settings do
      resources :groups
      resources :shifts
      # resources :seats do
      #   collection do
      #     get :bulk_edit
      #     get :assignment_by_shift
      #     get :assignment_form
      #     post :save_assignment
      #   end
      # end
      resources :supervisors do
        collection do
          get :reassign
        end
      end
      resources :account_managers do
        collection do
          get :reassign
        end
      end
      resources :operators do
        collection do
          get :assignment_form
          post :save_assignment
          match :delete_assignment, via: [:get, :put, :post, :patch, :delete]
        end
      end
      resources :task_types do
        collection do
          get :reason_codes_for_auto_app_or_reject
        end
      end
      resources :tracking_rules
      resources :task_calendars
    end
    resources :operators do
      member do
        put :relinquish_assigned
        put :relinquish_in_progress
        get :workspace
      end
    end
    resources :rosterings, :only => [:index] do
      collection do
        get :summary
      end
    end
    resources :tasks do
      collection do
        post :assign_to_operator
        post :save_assignments
      end
      member do
        get :request_close
        get :record_event
        put :event_update
        put :close
        put :relinquish
        get :map_view
      end
    end
    resources :documents
  end

  # resources :drivers do
  #   collection do
  #   end
  # end
  
  resources :drivers do
    match :ajax_create, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :ajax_new
      get :search
    end
    member do
      get :generate_otp
    end
  end
  resources :subscribed_drivers do
    match :ajax_create, :on => :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :search
    end
  end

  resources :dock_records do
    member do
     post :record_dock
    end
    collection do
     get :vehicle_list_for_dock_in
     get :cancel_dock_assignment
    end
  end

  resources :calendars
  
  match '/task_dashboards' => 'task_dashboards#index', :as => :task_dashboard, via: [:get, :put, :post, :patch, :delete]
  match '/hold_type_subscriptions/settings' => 'hold_type_subscriptions#settings', :as => :settings_hold_type_subscriptions, via: [:get, :put, :post, :patch, :delete]
  match '/hold_type_subscriptions/show_hold_type_subscriptions_list' => 'hold_type_subscriptions#show_hold_type_subscriptions_list', :as => :show_hold_type_subscriptions_list, via: [:get, :put, :post, :patch, :delete]
  match '/hold_type_subscriptions/show_default_hold_subscriptions_list' => 'hold_type_subscriptions#show_default_hold_subscriptions_list', :as => :show_default_hold_subscriptions_list, via: [:get, :put, :post, :patch, :delete]
  post '/hold_type_subscriptions/create_hold_task_type' => "hold_type_subscriptions#create_hold_task_type"
  post '/hold_type_subscriptions/create_default_hold_type' => "hold_type_subscriptions#create_default_hold_type"
  post '/hold_type_subscriptions/update_hold_task_type' => "hold_type_subscriptions#update_hold_task_type"
  get '/hold_type_subscriptions/edit_hold_status' => "hold_type_subscriptions#edit_hold_status", :as => :edit_hold_status_common
  get '/hold_type_subscriptions/request_revision' => "hold_type_subscriptions#request_revision", :as => :request_revision
  post '/hold_type_subscriptions/update_hold_status' => "hold_type_subscriptions#update_hold_status", :as => :update_hold_status_common
  post '/hold_type_subscriptions/update_revision_request' => "hold_type_subscriptions#update_revision_request", :as => :update_revision_request
  match '/hold_type_subscriptions/create_hold_task_type_mapping' => 'hold_type_subscriptions#create_hold_task_type_mapping', :as => :create_hold_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  match '/hold_type_subscriptions/create_default_hold_type_mapping' => 'hold_type_subscriptions#create_default_hold_type_mapping', :as => :create_default_hold_type_mapping, via: [:get, :put, :post, :patch, :delete]
  delete '/hold_type_subscriptions/destroy_hold_type_subscriptions/:id' => 'hold_type_subscriptions#destroy_hold_type_subscriptions', :as => :destroy_hold_type_subscriptions
  delete '/hold_type_subscriptions/destroy_default_hold_type/:id' => 'hold_type_subscriptions#destroy_default_hold_type', :as => :destroy_default_hold_type
  match '/task_dashboards' => 'task_dashboards#index', :as => :task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/inbox' => 'task_dashboards#inbox', :as => :inbox_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/assigned_tasks' => 'task_dashboards#assigned_tasks', :as => :assigned_tasks_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/outbox' => 'task_dashboards#outbox', :as => :outbox_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/inbox_search' => 'task_dashboards#inbox_search', :as => :inbox_search_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/assigned_tasks_search' => 'task_dashboards#assigned_tasks_search', :as => :assigned_tasks_search_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/outbox_search' => 'task_dashboards#outbox_search', :as => :outbox_search_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/update_task_status/:id' => 'task_dashboards#update_task_status', :as => :remote_task_update, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/re_create_approval_task/:id' => 'task_dashboards#re_create_approval_task', :as => :re_create_approval_task, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/cancel_or_reject_task_status/:id' => 'task_dashboards#cancel_or_reject_task_status', :as => :cancel_or_reject_task_status, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/edit_note/:id' => 'task_dashboards#edit_note', :as => :edit_note, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/assign_tasks/:id' => 'task_dashboards#assign_tasks', :as => :assign_tasks, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/approval_users/:id' => 'task_dashboards#approval_users', :as => :approval_users, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/assign_task_status/:id' => 'task_dashboards#assign_task_status', :as => :assign_task_status, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/show_task_detail/:id' => 'task_dashboards#show_task_detail', :as => :show_task_detail, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/create_execute_task' => 'task_dashboards#create_execute_task', :as => :create_execute_task, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/update_execute_task' => 'task_dashboards#update_execute_task', :as => :update_execute_task, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/fetch_users_for_execute_task' => 'task_dashboards#fetch_users_for_execute_task', :as => :fetch_users_for_execute_task, via: [:get]
  match '/revision_request_headers/view_weight_revision' => 'revision_request_headers#view_weight_revision', :as => :view_weight_revision, via: [:get, :put, :post, :patch, :delete]
  match '/revision_request_headers/view_charge_revision' => 'revision_request_headers#view_charge_revision', :as => :view_charge_revision, via: [:get, :put, :post, :patch, :delete]
  match '/revision_request_headers/show_revision_type_subscriptions_list' => 'revision_request_headers#show_revision_type_subscriptions_list', :as => :show_revision_type_subscriptions_list, via: [:get, :put, :post, :patch, :delete]
  match '/revision_request_headers/create_revision_task_type_mapping' => 'revision_request_headers#create_revision_task_type_mapping', :as => :create_revision_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  post '/revision_request_headers/create_revision_task_type' => "revision_request_headers#create_revision_task_type", :as => :create_revision_task_type
  post '/revision_request_headers/update_weight_revision' => "revision_request_headers#update_weight_revision", :as => :update_weight_revision
  delete '/revision_request_headers/destroy_revision_type_subscriptions/:id' => 'revision_request_headers#destroy_revision_type_subscriptions', :as => :destroy_revision_type_subscriptions

  match '/analytics/redirect' => 'analytics#redirect' , :as => :analytics_redirect, via: [:get, :put, :post, :patch, :delete]
  match '/analytics/view' => 'analytics#show_view', :as => :analytics_show_view, via: [:get, :put, :post, :patch, :delete]
  match '/:controller(/:action(/:id))', via: [:get, :put, :post, :patch, :delete]

  match '/vehicle_check_type_subscriptions/show_vehicle_check_type_subscriptions_list' => 'vehicle_check_type_subscriptions#show_vehicle_check_type_subscriptions_list', :as => :show_vehicle_check_type_subscriptions_list, via: [:get, :put, :post, :patch, :delete]
  match '/vehicle_check_type_subscriptions/create_vehicle_check_task_type_mapping' => 'vehicle_check_type_subscriptions#create_vehicle_check_task_type_mapping', :as => :create_vehicle_check_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  # match '/vehicle_check_type_subscriptions/create_vehicle_check_task_type_mapping' => 'vehicle_check_type_subscriptions#create_vehicle_check_task_type', :as => :create_vehicle_check_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  match '/vehicle_check_type_subscriptions/destroy_vehicle_check_type_subscriptions' => 'vehicle_check_type_subscriptions#destroy_vehicle_check_type_subscriptions', :as => :destroy_vehicle_check_type_subscriptions, via: [:get, :put, :post, :patch, :delete]

  match '/task_dashboards/tasks_summary' => 'task_dashboards#tasks_summary', :as => :tasks_summary_task_dashboards, via: [:get, :put, :post, :patch, :delete]
  match '/task_dashboards/bulk_approval_or_reject_form' => 'task_dashboards#bulk_approval_or_reject_form', :as => :bulk_approval_or_reject_form_task_dashboards, via: [:get]
  match '/integration/lanes/listing_lane', to: 'integration/trips#listing_lane', via: [:get]

  resources :support_utils, :only => [:new, :index] do
    collection do
      post :import
      get :download_file
    end
  end  

  resources :reports do
#     member do
#       get :destroy_metabase_schedule
#     end
    collection do
      get :new_metabase_schedule
      put :create_metabase_schedule
      match 'fetch_customer_emails', via: [:get, :put, :post, :patch, :delete]
    end
  end

  mount Sidekiq::Web => '/sidekiq'
  Sidekiq::Web.set :views, Rails.root.join("app/views/sidekiq")

  get '/job_search', to: 'completed_jobs#index'

end
