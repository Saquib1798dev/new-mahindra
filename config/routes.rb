Migration::Application.routes.draw do

  get "delivery_feedbacks/feedback"

  post "delivery_feedbacks/create_feedback"

  get "delivery_feedbacks/feedback_submission_message"

  get "delivery_feedbacks/responded"
  match '/delayed_job' => DelayedJobWeb, :anchor => false, :via => [:get, :post]

  resources :eway_apis
  resources :posts

  match '/check_list_headers/:id/populate_header_detail/:common_id/:type' => 'check_list_headers#populate_header_detail', :as => :populate_header_detail_check_list_header, via: [:get, :put, :post, :patch, :delete]
  post '/check_list_headers/:check_list_header_id/create_data_entry/:response_type_id/:response_type' => 'check_list_headers#create_data_entry', :as => :check_list_header_create_data_entry
  get '/check_list_headers/create_data_entry/:id' => "check_list_headers#show_header_detail", :as => :show_header_detail_check_list
  resources :check_list_headers do
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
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
  match '/', to: 'sessions#handle', via: [:get, :put, :post, :patch, :delete], as: :session
  get '/', to: 'sessions#new'
  post 'generate_otp', to: 'sessions#generate_otp'
  get 'check_conditions_before_generate_otp', to: 'sessions#check_conditions_before_generate_otp'
  get '/resend_otp', to: 'sessions#resend_otp'
  post 'verify_otp', to: 'sessions#verify_otp'
  get '/captcha_portal', to: 'sessions#new_with_captcha', as: :new_with_captcha
  get '/login', to: 'sessions#login', as: :login
  delete '/logout', to: 'sessions#destroy', as: :logout
  post '/login/captcha', to: 'sessions#create_with_captcha', as: :create_with_captcha

  # Tracking Routes
  get '/tracking', to: 'consignments#track_shipment', as: :tracking

  # Mobile Dashboard Routes
  get '/mobile/dashboard', to: 'mobile/dashboard#index', as: :mobile_dashboard
  get '/mobile/loading_supervisors', to: 'mobile/loading_supervisors#index', as: :loading_supervisor
  get '/mobile/ls/list_lr_detail', to: 'mobile/loading_supervisors#list_lr_detail', as: :list_lr_detail
  get '/mobile/ls/edit_vehicles', to: 'mobile/loading_supervisors#edit_vehicles', as: :mobile_edit_vehicles
  patch '/mobile/ls/update_vehicles', to: 'mobile/loading_supervisors#update_vehicles', as: :mobile_update_vehicles
  post '/mobile/ls/create_lr', to: 'mobile/loading_supervisors#create_lr', as: :mobile_create_lr
  get '/mobile/ls/manage_dispatch', to: 'mobile/loading_supervisors#manage_dispatch', as: :mobile_manage_dispatch

  # Mobile LRS Routes
  post '/mobile/lrs/record_pickup', to: 'mobile/lrs#record_pickup', as: :mobile_record_pickup_lrs
  post '/mobile/lrs/create_lrs', to: 'mobile/lrs#create_lrs', as: :mobile_create_lrs
  patch '/mobile/lrs/update_pickup', to: 'mobile/lrs#update_pickup', as: :mobile_update_pickup_lrs
  patch '/mobile/lrs/record_delivery(/:barcode)', to: 'mobile/lrs#record_delivery', as: :mobile_record_delivery_lrs
  patch '/mobile/lrs/update_delivery', to: 'mobile/lrs#update_delivery', as: :mobile_update_delivery_lrs
  patch '/mobile/lrs/record_pod(/:barcode)', to: 'mobile/lrs#record_pod', as: :mobile_record_pod_lrs
  patch '/mobile/lrs/update_pod', to: 'mobile/lrs#update_pod', as: :mobile_update_pod_lrs
  post '/mobile/lrs/record_secondary', to: 'mobile/lrs#record_secondary', as: :mobile_record_secondary_lrs
  patch '/mobile/lrs/update_secondary', to: 'mobile/lrs#update_secondary', as: :mobile_update_secondary_lrs
  get '/mobile/lrs/get_procurement_info', to: 'mobile/lrs#get_procurement_info', as: :mobile_get_procurement_info_lrs
  post '/mobile/lrs/validate_manifest_for_secondary', to: 'mobile/lrs#validate_manifest_for_secondary', as: :mobile_validate_manifest_for_secondary_lrs
  post '/mobile/lrs/validate_manifest_for_loading', to: 'mobile/lrs#validate_manifest_for_loading', as: :mobile_validate_manifest_for_loading_lrs
  post '/mobile/lrs/validate_manifest_for_unloading', to: 'mobile/lrs#validate_manifest_for_unloading', as: :mobile_validate_manifest_for_unloading_lrs
  post '/mobile/lrs/unload_trailer', to: 'mobile/lrs#unload_trailer', as: :mobile_unload_trailer_lrs
  patch '/mobile/lrs/unload_trailer_update', to: 'mobile/lrs#unload_trailer_update', as: :mobile_unload_trailer_update_lrs
  post '/mobile/lrs/validate_unload_trailer', to: 'mobile/lrs#validate_unload_trailer', as: :mobile_validate_unload_trailer_lrs
  post '/mobile/lrs/load_trailer', to: 'mobile/lrs#load_trailer', as: :mobile_load_trailer_lrs
  patch '/mobile/lrs/load_trailer_update', to: 'mobile/lrs#load_trailer_update', as: :mobile_load_trailer_update_lrs
  post '/mobile/lrs/validate_load_trailer', to: 'mobile/lrs#validate_load_trailer', as: :mobile_validate_load_trailer_lrs
  post '/mobile/lrs/load_trailer_by_package_scan', to: 'mobile/lrs#load_trailer_by_package_scan', as: :mobile_load_trailer_by_package_scan
  post '/mobile/lrs/unload_trailer_by_package_scan', to: 'mobile/lrs#unload_trailer_by_package_scan', as: :mobile_unload_trailer_by_package_scan
  get '/mobile/lrs/new_manifest_lr', to: 'mobile/lrs#new_manifest_lr', as: :mobile_new_manifest_lr
  post '/mobile/lrs/create_manifest_lr', to: 'mobile/lrs#create_manifest_lr', as: :mobile_create_manifest_lr
  patch '/mobile/lrs/manifest_lrs_record_delivery/:manifest_id', to: 'mobile/lrs#manifest_lrs_record_delivery', as: :mobile_manifest_lrs_record_delivery
  patch '/mobile/lrs/manifest_lrs_update_delivery', to: 'mobile/lrs#manifest_lrs_update_delivery', as: :mobile_manifest_lrs_update_delivery
  get '/mobile/lrs/get_lr_number_scan', to: 'mobile/lrs#get_lr_number_scan', as: :mobile_get_lr_number_scan

  get '/mobile/inventories/move_inventory', to: 'mobile/inventories#move_inventory', as: :mobile_move_inventories
  put '/mobile/inventories/move_inventory', to: 'mobile/inventories#move_inventory'
  post '/mobile/inventories/move_inventory', to: 'mobile/inventories#move_inventory'
  patch '/mobile/inventories/move_inventory', to: 'mobile/inventories#move_inventory'
  delete '/mobile/inventories/move_inventory', to: 'mobile/inventories#move_inventory'
  
  get '/mobile/inventories/putaway_inventory', to: 'mobile/inventories#putaway_inventory', as: :mobile_putaway_inventories
  put '/mobile/inventories/putaway_inventory', to: 'mobile/inventories#putaway_inventory'
  post '/mobile/inventories/putaway_inventory', to: 'mobile/inventories#putaway_inventory'
  patch '/mobile/inventories/putaway_inventory', to: 'mobile/inventories#putaway_inventory'
  delete '/mobile/inventories/putaway_inventory', to: 'mobile/inventories#putaway_inventory'
  
  get '/mobile/inventories/putaway_store_front_inventory', to: 'mobile/inventories#putaway_store_front_inventory', as: :mobile_putaway_store_front_inventories
  put '/mobile/inventories/putaway_store_front_inventory', to: 'mobile/inventories#putaway_store_front_inventory'
  post '/mobile/inventories/putaway_store_front_inventory', to: 'mobile/inventories#putaway_store_front_inventory'
  patch '/mobile/inventories/putaway_store_front_inventory', to: 'mobile/inventories#putaway_store_front_inventory'
  delete '/mobile/inventories/putaway_store_front_inventory', to: 'mobile/inventories#putaway_store_front_inventory'

# Mobile Manifests Routes
get '/mobile/manifests/new', to: 'mobile/manifests#new', as: :mobile_trip_new
put '/mobile/manifests/new', to: 'mobile/manifests#new'
post '/mobile/manifests/new', to: 'mobile/manifests#new'
patch '/mobile/manifests/new', to: 'mobile/manifests#new'
delete '/mobile/manifests/new', to: 'mobile/manifests#new'

get '/mobile/manifests/index', to: 'mobile/manifests#index', as: :mobile_trips
put '/mobile/manifests/index', to: 'mobile/manifests#index'
post '/mobile/manifests/index', to: 'mobile/manifests#index'
patch '/mobile/manifests/index', to: 'mobile/manifests#index'
delete '/mobile/manifests/index', to: 'mobile/manifests#index'

get '/mobile/manifests/search', to: 'mobile/manifests#search', as: :mobile_trips_search
put '/mobile/manifests/search', to: 'mobile/manifests#search'
post '/mobile/manifests/search', to: 'mobile/manifests#search'
patch '/mobile/manifests/search', to: 'mobile/manifests#search'
delete '/mobile/manifests/search', to: 'mobile/manifests#search'

get '/mobile/manifests/get_vehicle_number', to: 'mobile/manifests#get_vehicle_number', as: :mobile_trips_get_vehicle_number
put '/mobile/manifests/get_vehicle_number', to: 'mobile/manifests#get_vehicle_number'
post '/mobile/manifests/get_vehicle_number', to: 'mobile/manifests#get_vehicle_number'
patch '/mobile/manifests/get_vehicle_number', to: 'mobile/manifests#get_vehicle_number'
delete '/mobile/manifests/get_vehicle_number', to: 'mobile/manifests#get_vehicle_number'

get '/mobile/manifests/create', to: 'mobile/manifests#create', as: :mobile_trip_create
put '/mobile/manifests/create', to: 'mobile/manifests#create'
post '/mobile/manifests/create', to: 'mobile/manifests#create'
patch '/mobile/manifests/create', to: 'mobile/manifests#create'
delete '/mobile/manifests/create', to: 'mobile/manifests#create'

get '/mobile/manifests/user_trips', to: 'mobile/manifests#user_trips', as: :mobile_manage_trip_index
put '/mobile/manifests/user_trips', to: 'mobile/manifests#user_trips'
post '/mobile/manifests/user_trips', to: 'mobile/manifests#user_trips'
patch '/mobile/manifests/user_trips', to: 'mobile/manifests#user_trips'
delete '/mobile/manifests/user_trips', to: 'mobile/manifests#user_trips'

get '/mobile/manifests/:manifest_id/show', to: 'mobile/manifests#show', as: :mobile_trip_show
put '/mobile/manifests/:manifest_id/show', to: 'mobile/manifests#show'
post '/mobile/manifests/:manifest_id/show', to: 'mobile/manifests#show'
patch '/mobile/manifests/:manifest_id/show', to: 'mobile/manifests#show'
delete '/mobile/manifests/:manifest_id/show', to: 'mobile/manifests#show'

get '/mobile/manifests/:manifest_id', to: 'mobile/manifests#trip', as: :mobile_manage_trip
put '/mobile/manifests/:manifest_id', to: 'mobile/manifests#trip'
post '/mobile/manifests/:manifest_id', to: 'mobile/manifests#trip'
patch '/mobile/manifests/:manifest_id', to: 'mobile/manifests#trip'
delete '/mobile/manifests/:manifest_id', to: 'mobile/manifests#trip'

get '/mobile/auto_completes/driver_name', to: 'mobile/auto_completes#driver_name', as: :mobile_auto_complete_driver_name

get '/mobile/manifests/:manifest_id/close', to: 'mobile/manifests#close', as: :mobile_trip_close
put '/mobile/manifests/:manifest_id/close', to: 'mobile/manifests#close'
post '/mobile/manifests/:manifest_id/close', to: 'mobile/manifests#close'
patch '/mobile/manifests/:manifest_id/close', to: 'mobile/manifests#close'
delete '/mobile/manifests/:manifest_id/close', to: 'mobile/manifests#close'

get '/mobile/manifests/:manifest_id/check_list', to: 'mobile/manifests#check_list', as: :mobile_trip_check_list
put '/mobile/manifests/:manifest_id/check_list', to: 'mobile/manifests#check_list'
post '/mobile/manifests/:manifest_id/check_list', to: 'mobile/manifests#check_list'
patch '/mobile/manifests/:manifest_id/check_list', to: 'mobile/manifests#check_list'
delete '/mobile/manifests/:manifest_id/check_list', to: 'mobile/manifests#check_list'

get '/mobile/manifests/:manifest_id/update_close', to: 'mobile/manifests#update_close', as: :mobile_trip_update_close
put '/mobile/manifests/:manifest_id/update_close', to: 'mobile/manifests#update_close'
post '/mobile/manifests/:manifest_id/update_close', to: 'mobile/manifests#update_close'
patch '/mobile/manifests/:manifest_id/update_close', to: 'mobile/manifests#update_close'
delete '/mobile/manifests/:manifest_id/update_close', to: 'mobile/manifests#update_close'

get '/mobile/manifests/:manifest_id/dispatch_trip', to: 'mobile/manifests#dispatch_trip', as: :mobile_trip_dispatch_trip
put '/mobile/manifests/:manifest_id/dispatch_trip', to: 'mobile/manifests#dispatch_trip'
post '/mobile/manifests/:manifest_id/dispatch_trip', to: 'mobile/manifests#dispatch_trip'
patch '/mobile/manifests/:manifest_id/dispatch_trip', to: 'mobile/manifests#dispatch_trip'
delete '/mobile/manifests/:manifest_id/dispatch_trip', to: 'mobile/manifests#dispatch_trip'

get '/mobile/manifests/dispatch_form(/:manifest_id)', to: 'mobile/manifests#dispatch_form', as: :mobile_manage_trip_dispatch_form
put '/mobile/manifests/dispatch_form(/:manifest_id)', to: 'mobile/manifests#dispatch_form'
post '/mobile/manifests/dispatch_form(/:manifest_id)', to: 'mobile/manifests#dispatch_form'
patch '/mobile/manifests/dispatch_form(/:manifest_id)', to: 'mobile/manifests#dispatch_form'
delete '/mobile/manifests/dispatch_form(/:manifest_id)', to: 'mobile/manifests#dispatch_form'

get '/mobile/manifests/dispatch_update(/:manifest_id)', to: 'mobile/manifests#dispatch_update', as: :mobile_manage_trip_dispatch_update
put '/mobile/manifests/dispatch_update(/:manifest_id)', to: 'mobile/manifests#dispatch_update'
post '/mobile/manifests/dispatch_update(/:manifest_id)', to: 'mobile/manifests#dispatch_update'
patch '/mobile/manifests/dispatch_update(/:manifest_id)', to: 'mobile/manifests#dispatch_update'
delete '/mobile/manifests/dispatch_update(/:manifest_id)', to: 'mobile/manifests#dispatch_update'

get '/mobile/manifests/:manifest_id/update_check_list', to: 'mobile/manifests#update_check_list', as: :mobile_trip_update_check_list
put '/mobile/manifests/:manifest_id/update_check_list', to: 'mobile/manifests#update_check_list'
post '/mobile/manifests/:manifest_id/update_check_list', to: 'mobile/manifests#update_check_list'
patch '/mobile/manifests/:manifest_id/update_check_list', to: 'mobile/manifests#update_check_list'
delete '/mobile/manifests/:manifest_id/update_check_list', to: 'mobile/manifests#update_check_list'

get '/mobile/manifests/manifest_delivery_lrs/:manifest_id', to: 'mobile/manifests#manifest_delivery_lrs', as: :mobile_manage_trip_delivery_lrs
put '/mobile/manifests/manifest_delivery_lrs/:manifest_id', to: 'mobile/manifests#manifest_delivery_lrs'
post '/mobile/manifests/manifest_delivery_lrs/:manifest_id', to: 'mobile/manifests#manifest_delivery_lrs'
patch '/mobile/manifests/manifest_delivery_lrs/:manifest_id', to: 'mobile/manifests#manifest_delivery_lrs'
delete '/mobile/manifests/manifest_delivery_lrs/:manifest_id', to: 'mobile/manifests#manifest_delivery_lrs'

  # Mobile Attachments Routes
  get '/mobile/attachments/new', to: 'mobile/attachments#new', as: :mobile_attachments_new
  put '/mobile/attachments/new', to: 'mobile/attachments#new'
  post '/mobile/attachments/new', to: 'mobile/attachments#new'
  patch '/mobile/attachments/new', to: 'mobile/attachments#new'
  delete '/mobile/attachments/new', to: 'mobile/attachments#new'

  get '/mobile/attachments/create', to: 'mobile/attachments#create', as: :mobile_attachments_create
  put '/mobile/attachments/create', to: 'mobile/attachments#create'
  post '/mobile/attachments/create', to: 'mobile/attachments#create'
  patch '/mobile/attachments/create', to: 'mobile/attachments#create'
  delete '/mobile/attachments/create', to: 'mobile/attachments#create'

  # Admin Routes
  get '/admin', to: 'admin/staffs#index', as: :admin
  put '/admin', to: 'admin/staffs#index'
  post '/admin', to: 'admin/staffs#index'
  patch '/admin', to: 'admin/staffs#index'
  delete '/admin', to: 'admin/staffs#index'

  # Admin Settings Routes
  get 'admin/settings', to: 'admin/tasks#settings', as: :admin_settings
  put 'admin/settings', to: 'admin/tasks#settings'
  post 'admin/settings', to: 'admin/tasks#settings'
  patch 'admin/settings', to: 'admin/tasks#settings'
  delete 'admin/settings', to: 'admin/tasks#settings'

  # Dashboard Routes
  get '/dashboard', to: 'dashboard#index', as: :dashboard
  put '/dashboard', to: 'dashboard#index'
  post '/dashboard', to: 'dashboard#index'
  patch '/dashboard', to: 'dashboard#index'
  delete '/dashboard', to: 'dashboard#index'

  get '/search', to: 'dashboard#search', as: :search
  put '/search', to: 'dashboard#search'
  post '/search', to: 'dashboard#search'
  patch '/search', to: 'dashboard#search'
  delete '/search', to: 'dashboard#search'

  get '/quick_search', to: 'dashboard#quick_search', as: :quick_search
  put '/quick_search', to: 'dashboard#quick_search'
  post '/quick_search', to: 'dashboard#quick_search'
  patch '/quick_search', to: 'dashboard#quick_search'
  delete '/quick_search', to: 'dashboard#quick_search'

  get '/bulk_recompute_form', to: 'dashboard#bulk_recompute_form', as: :bulk_recompute_form
  put '/bulk_recompute_form', to: 'dashboard#bulk_recompute_form'
  post '/bulk_recompute_form', to: 'dashboard#bulk_recompute_form'
  patch '/bulk_recompute_form', to: 'dashboard#bulk_recompute_form'
  delete '/bulk_recompute_form', to: 'dashboard#bulk_recompute_form'

  get '/bulk_recompute', to: 'dashboard#bulk_recompute', as: :bulk_recompute
  put '/bulk_recompute', to: 'dashboard#bulk_recompute'
  post '/bulk_recompute', to: 'dashboard#bulk_recompute'
  patch '/bulk_recompute', to: 'dashboard#bulk_recompute'
  delete '/bulk_recompute', to: 'dashboard#bulk_recompute'

  get '/fetch_contracts', to: 'dashboard#fetch_contracts', as: :fetch_contracts
  put '/fetch_contracts', to: 'dashboard#fetch_contracts'
  post '/fetch_contracts', to: 'dashboard#fetch_contracts'
  patch '/fetch_contracts', to: 'dashboard#fetch_contracts'
  delete '/fetch_contracts', to: 'dashboard#fetch_contracts'


# Dashboard Routes
  get '/email_multiple_lrs_form', to: 'dashboard#email_multiple_lrs_form', as: :email_multiple_lrs_form
  put '/email_multiple_lrs_form', to: 'dashboard#email_multiple_lrs_form'
  post '/email_multiple_lrs_form', to: 'dashboard#email_multiple_lrs_form'
  patch '/email_multiple_lrs_form', to: 'dashboard#email_multiple_lrs_form'
  delete '/email_multiple_lrs_form', to: 'dashboard#email_multiple_lrs_form'

  get '/email_multiple_lrs', to: 'dashboard#email_multiple_lrs', as: :email_multiple_lrs
  put '/email_multiple_lrs', to: 'dashboard#email_multiple_lrs'
  post '/email_multiple_lrs', to: 'dashboard#email_multiple_lrs'
  patch '/email_multiple_lrs', to: 'dashboard#email_multiple_lrs'
  delete '/email_multiple_lrs', to: 'dashboard#email_multiple_lrs'

  get '/settings', to: 'dashboard#settings', as: :settings
  put '/settings', to: 'dashboard#settings'
  post '/settings', to: 'dashboard#settings'
  patch '/settings', to: 'dashboard#settings'
  delete '/settings', to: 'dashboard#settings'

  get '/feedback', to: 'dashboard#feedback', as: :feedback
  put '/feedback', to: 'dashboard#feedback'
  post '/feedback', to: 'dashboard#feedback'
  patch '/feedback', to: 'dashboard#feedback'
  delete '/feedback', to: 'dashboard#feedback'

  get '/submit_feedback', to: 'dashboard#submit_feedback', as: :submit_feedback
  put '/submit_feedback', to: 'dashboard#submit_feedback'
  post '/submit_feedback', to: 'dashboard#submit_feedback'
  patch '/submit_feedback', to: 'dashboard#submit_feedback'
  delete '/submit_feedback', to: 'dashboard#submit_feedback'

  get '/help', to: 'dashboard#help', as: :help
  put '/help', to: 'dashboard#help'
  post '/help', to: 'dashboard#help'
  patch '/help', to: 'dashboard#help'
  delete '/help', to: 'dashboard#help'

  get '/coming_soon', to: 'sessions#feature_not_available', as: :coming_soon
  put '/coming_soon', to: 'sessions#feature_not_available'
  post '/coming_soon', to: 'sessions#feature_not_available'
  patch '/coming_soon', to: 'sessions#feature_not_available'
  delete '/coming_soon', to: 'sessions#feature_not_available'

  get '/lanes/:id/set_distance', to: 'lanes#set_distance', as: :lane_set_distance
  put '/lanes/:id/set_distance', to: 'lanes#set_distance'
  post '/lanes/:id/set_distance', to: 'lanes#set_distance'
  patch '/lanes/:id/set_distance', to: 'lanes#set_distance'
  delete '/lanes/:id/set_distance', to: 'lanes#set_distance'

  get '/simple_captcha/:action', to: 'simple_captcha#index', as: :simple_captcha
  put '/simple_captcha/:action', to: 'simple_captcha#index'
  post '/simple_captcha/:action', to: 'simple_captcha#index'
  patch '/simple_captcha/:action', to: 'simple_captcha#index'
  delete '/simple_captcha/:action', to: 'simple_captcha#index'

  get '/admin/new_sp', to: 'admin/users#new_sp', as: :new_sp
  put '/admin/new_sp', to: 'admin/users#new_sp'
  post '/admin/new_sp', to: 'admin/users#new_sp'
  patch '/admin/new_sp', to: 'admin/users#new_sp'
  delete '/admin/new_sp', to: 'admin/users#new_sp'

  get '/admin/create_sp', to: 'admin/users#create_sp', as: :create_sp
  put '/admin/create_sp', to: 'admin/users#create_sp'
  post '/admin/create_sp', to: 'admin/users#create_sp'
  patch '/admin/create_sp', to: 'admin/users#create_sp'
  delete '/admin/create_sp', to: 'admin/users#create_sp'

  get 'reports', to: 'reports#home', as: :reports
  put 'reports', to: 'reports#home'
  post 'reports', to: 'reports#home'
  patch 'reports', to: 'reports#home'
  delete 'reports', to: 'reports#home'

  get 'delivery_summary_report', to: 'reports#delivery_summary_report', as: :delivery_summary_report
  put 'delivery_summary_report', to: 'reports#delivery_summary_report'
  post 'delivery_summary_report', to: 'reports#delivery_summary_report'
  patch 'delivery_summary_report', to: 'reports#delivery_summary_report'
  delete 'delivery_summary_report', to: 'reports#delivery_summary_report'

  get '/reports/delivery_report', to: 'reports#delivery_report', as: :delivery_report
  put '/reports/delivery_report', to: 'reports#delivery_report'
  post '/reports/delivery_report', to: 'reports#delivery_report'
  patch '/reports/delivery_report', to: 'reports#delivery_report'
  delete '/reports/delivery_report', to: 'reports#delivery_report'

  get '/reports/proc_efficiency_report', to: 'reports#proc_efficiency_report', as: :proc_efficiency_report
  put '/reports/proc_efficiency_report', to: 'reports#proc_efficiency_report'
  post '/reports/proc_efficiency_report', to: 'reports#proc_efficiency_report'
  patch '/reports/proc_efficiency_report', to: 'reports#proc_efficiency_report'
  delete '/reports/proc_efficiency_report', to: 'reports#proc_efficiency_report'

  get 'cost_contributers_list', to: 'reports#cost_contributers_list', as: :cost_contributers_list

  get '/reports/monthly_target_report', to: 'reports#monthly_target_report', as: :monthly_target_report
  put '/reports/monthly_target_report', to: 'reports#monthly_target_report'
  post '/reports/monthly_target_report', to: 'reports#monthly_target_report'
  patch '/reports/monthly_target_report', to: 'reports#monthly_target_report'
  delete '/reports/monthly_target_report', to: 'reports#monthly_target_report'

  get 'shipment_summary_report', to: 'reports#shipment_summary_report', as: :shipment_summary_report
  put 'shipment_summary_report', to: 'reports#shipment_summary_report'
  post 'shipment_summary_report', to: 'reports#shipment_summary_report'
  patch 'shipment_summary_report', to: 'reports#shipment_summary_report'
  delete 'shipment_summary_report', to: 'reports#shipment_summary_report'

  get 'secondary_lr_or_challan_report', to: 'reports#secondary_lr_or_challan_report', as: :secondary_lr_or_challan_report
  put 'secondary_lr_or_challan_report', to: 'reports#secondary_lr_or_challan_report'
  post 'secondary_lr_or_challan_report', to: 'reports#secondary_lr_or_challan_report'
  patch 'secondary_lr_or_challan_report', to: 'reports#secondary_lr_or_challan_report'
  delete 'secondary_lr_or_challan_report', to: 'reports#secondary_lr_or_challan_report'

  get 'request_status_report', to: 'reports#request_status_report', as: :request_status_report
  put 'request_status_report', to: 'reports#request_status_report'
  post 'request_status_report', to: 'reports#request_status_report'
  patch 'request_status_report', to: 'reports#request_status_report'
  delete 'request_status_report', to: 'reports#request_status_report'

  get 'consignment_status_report', to: 'reports#consignment_status_report', as: :consignment_status_report
  put 'consignment_status_report', to: 'reports#consignment_status_report'
  post 'consignment_status_report', to: 'reports#consignment_status_report'
  patch 'consignment_status_report', to: 'reports#consignment_status_report'
  delete 'consignment_status_report', to: 'reports#consignment_status_report'

  get 'consignment_events_report', to: 'reports#consignment_events_report', as: :consignment_events_report
  put 'consignment_events_report', to: 'reports#consignment_events_report'
  post 'consignment_events_report', to: 'reports#consignment_events_report'
  patch 'consignment_events_report', to: 'reports#consignment_events_report'
  delete 'consignment_events_report', to: 'reports#consignment_events_report'

  get '/reports/inventory_audit_report', to: 'reports#inventory_audit_report', as: :inventory_audit_report
  put '/reports/inventory_audit_report', to: 'reports#inventory_audit_report'
  post '/reports/inventory_audit_report', to: 'reports#inventory_audit_report'
  patch '/reports/inventory_audit_report', to: 'reports#inventory_audit_report'
  delete '/reports/inventory_audit_report', to: 'reports#inventory_audit_report'

  get '/reports/inventory_report', to: 'reports#inventory_report', as: :inventory_report
  put '/reports/inventory_report', to: 'reports#inventory_report'
  post '/reports/inventory_report', to: 'reports#inventory_report'
  patch '/reports/inventory_report', to: 'reports#inventory_report'
  delete '/reports/inventory_report', to: 'reports#inventory_report'

  get '/reports/empty_locations_report', to: 'reports#empty_locations_report', as: :empty_locations_report
  put '/reports/empty_locations_report', to: 'reports#empty_locations_report'
  post '/reports/empty_locations_report', to: 'reports#empty_locations_report'
  patch '/reports/empty_locations_report', to: 'reports#empty_locations_report'
  delete '/reports/empty_locations_report', to: 'reports#empty_locations_report'

  get '/reports/download_report_zip', to: 'reports#download_report_zip', as: :download_report_zip
  put '/reports/download_report_zip', to: 'reports#download_report_zip'
  post '/reports/download_report_zip', to: 'reports#download_report_zip'
  patch '/reports/download_report_zip', to: 'reports#download_report_zip'
  delete '/reports/download_report_zip', to: 'reports#download_report_zip'

  get 'service_provider_delivery_performance_report', to: 'reports#service_provider_delivery_performance_report', as: :service_provider_delivery_performance_report
  put 'service_provider_delivery_performance_report', to: 'reports#service_provider_delivery_performance_report'
  post 'service_provider_delivery_performance_report', to: 'reports#service_provider_delivery_performance_report'
  patch 'service_provider_delivery_performance_report', to: 'reports#service_provider_delivery_performance_report'
  delete 'service_provider_delivery_performance_report', to: 'reports#service_provider_delivery_performance_report'

  get 'customer_delivery_performance_report', to: 'reports#customer_delivery_performance_report', as: :customer_delivery_performance_report
  put 'customer_delivery_performance_report', to: 'reports#customer_delivery_performance_report'
  post 'customer_delivery_performance_report', to: 'reports#customer_delivery_performance_report'
  patch 'customer_delivery_performance_report', to: 'reports#customer_delivery_performance_report'
  delete 'customer_delivery_performance_report', to: 'reports#customer_delivery_performance_report'

  get 'delivery_performance_report_consignment_list', to: 'reports#delivery_performance_report_consignment_list', as: :delivery_performance_report_consignment_list

  get 'vehicle_pl_report_trip_list', to: 'reports#vehicle_pl_report_trip_list', as: :vehicle_pl_report_trip_list

  get 'trip_schedule_performance_report', to: 'reports#trip_schedule_performance_report', as: :trip_schedule_performance_report
  put 'trip_schedule_performance_report', to: 'reports#trip_schedule_performance_report'
  post 'trip_schedule_performance_report', to: 'reports#trip_schedule_performance_report'
  patch 'trip_schedule_performance_report', to: 'reports#trip_schedule_performance_report'
  delete 'trip_schedule_performance_report', to: 'reports#trip_schedule_performance_report'

  get 'trip_schedule_performance_report_enhanced', to: 'reports#trip_schedule_performance_report_enhanced', as: :trip_schedule_performance_report_enhanced
  put 'trip_schedule_performance_report_enhanced', to: 'reports#trip_schedule_performance_report_enhanced'
  post 'trip_schedule_performance_report_enhanced', to: 'reports#trip_schedule_performance_report_enhanced'
  patch 'trip_schedule_performance_report_enhanced', to: 'reports#trip_schedule_performance_report_enhanced'
  delete 'trip_schedule_performance_report_enhanced', to: 'reports#trip_schedule_performance_report_enhanced'

  get 'secondary_customer_report', to: 'reports#secondary_customer_report', as: :secondary_customer_report
  put 'secondary_customer_report', to: 'reports#secondary_customer_report'
  post 'secondary_customer_report', to: 'reports#secondary_customer_report'
  patch 'secondary_customer_report', to: 'reports#secondary_customer_report'
  delete 'secondary_customer_report', to: 'reports#secondary_customer_report'

  get 'service_lane_report', to: 'reports#service_lane_report', as: :service_lane_report
  put 'service_lane_report', to: 'reports#service_lane_report'
  post 'service_lane_report', to: 'reports#service_lane_report'
  patch 'service_lane_report', to: 'reports#service_lane_report'
  delete 'service_lane_report', to: 'reports#service_lane_report'

  get 'city_report', to: 'reports#city_report', as: :city_report
  put 'city_report', to: 'reports#city_report'
  post 'city_report', to: 'reports#city_report'
  patch 'city_report', to: 'reports#city_report'
  delete 'city_report', to: 'reports#city_report'

  get 'consignment_monitoring_report', to: 'reports#consignment_monitoring_report', as: :consignment_monitoring_report
  put 'consignment_monitoring_report', to: 'reports#consignment_monitoring_report'
  post 'consignment_monitoring_report', to: 'reports#consignment_monitoring_report'
  patch 'consignment_monitoring_report', to: 'reports#consignment_monitoring_report'
  delete 'consignment_monitoring_report', to: 'reports#consignment_monitoring_report'

  get 'consignment_monitoring_report_lr_list', to: 'reports#consignment_monitoring_report_lr_list', as: :consignment_monitoring_report_lr_list
  put 'consignment_monitoring_report_lr_list', to: 'reports#consignment_monitoring_report_lr_list'
  post 'consignment_monitoring_report_lr_list', to: 'reports#consignment_monitoring_report_lr_list'
  patch 'consignment_monitoring_report_lr_list', to: 'reports#consignment_monitoring_report_lr_list'
  delete 'consignment_monitoring_report_lr_list', to: 'reports#consignment_monitoring_report_lr_list'

  get 'trip_monitoring_report', to: 'reports#trip_monitoring_report', as: :trip_monitoring_report
  put 'trip_monitoring_report', to: 'reports#trip_monitoring_report'
  post 'trip_monitoring_report', to: 'reports#trip_monitoring_report'
  patch 'trip_monitoring_report', to: 'reports#trip_monitoring_report'
  delete 'trip_monitoring_report', to: 'reports#trip_monitoring_report'

  get 'trip_monitoring_report_trip_list', to: 'reports#trip_monitoring_report_trip_list', as: :trip_monitoring_report_trip_list
  put 'trip_monitoring_report_trip_list', to: 'reports#trip_monitoring_report_trip_list'
  post 'trip_monitoring_report_trip_list', to: 'reports#trip_monitoring_report_trip_list'
  patch 'trip_monitoring_report_trip_list', to: 'reports#trip_monitoring_report_trip_list'
  delete 'trip_monitoring_report_trip_list', to: 'reports#trip_monitoring_report_trip_list'

  get 'freight_invoice_monitoring_report', to: 'reports#freight_invoice_monitoring_report', as: :freight_invoice_monitoring_report
  put 'freight_invoice_monitoring_report', to: 'reports#freight_invoice_monitoring_report'
  post 'freight_invoice_monitoring_report', to: 'reports#freight_invoice_monitoring_report'
  patch 'freight_invoice_monitoring_report', to: 'reports#freight_invoice_monitoring_report'
  delete 'freight_invoice_monitoring_report', to: 'reports#freight_invoice_monitoring_report'

  get 'freight_invoice_monitoring_report_lr_list', to: 'reports#freight_invoice_monitoring_report_lr_list', as: :freight_invoice_monitoring_report_lr_list
  put 'freight_invoice_monitoring_report_lr_list', to: 'reports#freight_invoice_monitoring_report_lr_list'
  post 'freight_invoice_monitoring_report_lr_list', to: 'reports#freight_invoice_monitoring_report_lr_list'
  patch 'freight_invoice_monitoring_report_lr_list', to: 'reports#freight_invoice_monitoring_report_lr_list'
  delete 'freight_invoice_monitoring_report_lr_list', to: 'reports#freight_invoice_monitoring_report_lr_list'

  get 'freight_contract_report', to: 'reports#freight_contract_report', as: :freight_contract_report
  put 'freight_contract_report', to: 'reports#freight_contract_report'
  post 'freight_contract_report', to: 'reports#freight_contract_report'
  patch 'freight_contract_report', to: 'reports#freight_contract_report'
  delete 'freight_contract_report', to: 'reports#freight_contract_report'

  get 'zero_freight_charge_report', to: 'reports#zero_freight_charge_report', as: :zero_freight_charge_report
  put 'zero_freight_charge_report', to: 'reports#zero_freight_charge_report'
  post 'zero_freight_charge_report', to: 'reports#zero_freight_charge_report'
  patch 'zero_freight_charge_report', to: 'reports#zero_freight_charge_report'
  delete 'zero_freight_charge_report', to: 'reports#zero_freight_charge_report'

  get 'rfp_report', to: 'reports#rfp_report', as: :rfp_report
  put 'rfp_report', to: 'reports#rfp_report'
  post 'rfp_report', to: 'reports#rfp_report'
  patch 'rfp_report', to: 'reports#rfp_report'
  delete 'rfp_report', to: 'reports#rfp_report'

  get 'delivery_delay_analysis_report', to: 'reports#delivery_delay_analysis_report', as: :delivery_delay_analysis_report
  put 'delivery_delay_analysis_report', to: 'reports#delivery_delay_analysis_report'
  post 'delivery_delay_analysis_report', to: 'reports#delivery_delay_analysis_report'
  patch 'delivery_delay_analysis_report', to: 'reports#delivery_delay_analysis_report'
  delete 'delivery_delay_analysis_report', to: 'reports#delivery_delay_analysis_report'

  get 'delivery_delay_analysis_consignment_list', to: 'reports#delivery_delay_analysis_consignment_list', as: :delivery_delay_analysis_consignment_list

  get 'vehicle_utilization_report', to: 'reports#vehicle_utilization_report', as: :vehicle_utilization_report
  put 'vehicle_utilization_report', to: 'reports#vehicle_utilization_report'
  post 'vehicle_utilization_report', to: 'reports#vehicle_utilization_report'
  patch 'vehicle_utilization_report', to: 'reports#vehicle_utilization_report'
  delete 'vehicle_utilization_report', to: 'reports#vehicle_utilization_report'

  get 'vehicle_or_driver_performance_report', to: 'reports#vehicle_or_driver_performance_report', as: :vehicle_or_driver_performance_report
  put 'vehicle_or_driver_performance_report', to: 'reports#vehicle_or_driver_performance_report'
  post 'vehicle_or_driver_performance_report', to: 'reports#vehicle_or_driver_performance_report'
  patch 'vehicle_or_driver_performance_report', to: 'reports#vehicle_or_driver_performance_report'
  delete 'vehicle_or_driver_performance_report', to: 'reports#vehicle_or_driver_performance_report'

  get 'vehicle_or_driver_performance_report_trip_list', to: 'reports#vehicle_or_driver_performance_report_trip_list', as: :vehicle_or_driver_performance_report_trip_list

  get 'temperature_compliance_report', to: 'reports#temperature_compliance_report', as: :temperature_compliance_report
  put 'temperature_compliance_report', to: 'reports#temperature_compliance_report'
  post 'temperature_compliance_report', to: 'reports#temperature_compliance_report'
  patch 'temperature_compliance_report', to: 'reports#temperature_compliance_report'
  delete 'temperature_compliance_report', to: 'reports#temperature_compliance_report'

  get 'freight_invoice_report', to: 'reports#freight_invoice_report', as: :freight_invoice_report
  put 'freight_invoice_report', to: 'reports#freight_invoice_report'
  post 'freight_invoice_report', to: 'reports#freight_invoice_report'
  patch 'freight_invoice_report', to: 'reports#freight_invoice_report'
  delete 'freight_invoice_report', to: 'reports#freight_invoice_report'

  get 'revenue_report', to: 'reports#revenue_report', as: :revenue_report
  put 'revenue_report', to: 'reports#revenue_report'
  post 'revenue_report', to: 'reports#revenue_report'
  patch 'revenue_report', to: 'reports#revenue_report'
  delete 'revenue_report', to: 'reports#revenue_report'

  get 'vehicle_pl_report', to: 'reports#vehicle_pl_report', as: :vehicle_pl_report
  put 'vehicle_pl_report', to: 'reports#vehicle_pl_report'
  post 'vehicle_pl_report', to: 'reports#vehicle_pl_report'
  patch 'vehicle_pl_report', to: 'reports#vehicle_pl_report'
  delete 'vehicle_pl_report', to: 'reports#vehicle_pl_report'

  get 'pl_report', to: 'reports#pl_report', as: :pl_report
  put 'pl_report', to: 'reports#pl_report'
  post 'pl_report', to: 'reports#pl_report'
  patch 'pl_report', to: 'reports#pl_report'
  delete 'pl_report', to: 'reports#pl_report'

  get 'pl_report_list', to: 'reports#pl_report_list', as: :pl_report_list
  put 'pl_report_list', to: 'reports#pl_report_list'
  post 'pl_report_list', to: 'reports#pl_report_list'
  patch 'pl_report_list', to: 'reports#pl_report_list'
  delete 'pl_report_list', to: 'reports#pl_report_list'

  get 'eway_bill_report', to: 'reports#eway_bill_report', as: :eway_bill_report
  put 'eway_bill_report', to: 'reports#eway_bill_report'
  post 'eway_bill_report', to: 'reports#eway_bill_report'
  patch 'eway_bill_report', to: 'reports#eway_bill_report'
  delete 'eway_bill_report', to: 'reports#eway_bill_report'

  get 'facility_pair_distance_report', to: 'reports#facility_pair_distance_report', as: :facility_pair_distance_report
  put 'facility_pair_distance_report', to: 'reports#facility_pair_distance_report'
  post 'facility_pair_distance_report', to: 'reports#facility_pair_distance_report'
  patch 'facility_pair_distance_report', to: 'reports#facility_pair_distance_report'
  delete 'facility_pair_distance_report', to: 'reports#facility_pair_distance_report'

  get 'indent_status_report', to: 'reports#indent_status_report', as: :indent_status_report
  put 'indent_status_report', to: 'reports#indent_status_report'
  post 'indent_status_report', to: 'reports#indent_status_report'
  patch 'indent_status_report', to: 'reports#indent_status_report'
  delete 'indent_status_report', to: 'reports#indent_status_report'

  get 'indent_status_report_list', to: 'reports#indent_status_report_list', as: :indent_status_report_list
  put 'indent_status_report_list', to: 'reports#indent_status_report_list'
  post 'indent_status_report_list', to: 'reports#indent_status_report_list'
  patch 'indent_status_report_list', to: 'reports#indent_status_report_list'
  delete 'indent_status_report_list', to: 'reports#indent_status_report_list'

  get 'operator_logout_report', to: 'reports#operator_logout_report', as: :operator_logout_report
  put 'operator_logout_report', to: 'reports#operator_logout_report'
  post 'operator_logout_report', to: 'reports#operator_logout_report'
  patch 'operator_logout_report', to: 'reports#operator_logout_report'
  delete 'operator_logout_report', to: 'reports#operator_logout_report'

  get 'service_order_report', to: 'reports#service_order_report', as: :service_order_report
  post 'service_order_report', to: 'reports#service_order_report'

  get 'populate_supplementary_services_list', to: 'reports#populate_supplementary_services_list', as: :populate_supplementary_services_list
  post 'populate_supplementary_services_list', to: 'reports#populate_supplementary_services_list'
 

# Regular routes
get :send_report, to: 'reports#send_report', as: :send_report

# Shippers controller with all HTTP verbs
get '/transporters', to: 'shippers#service_provider_list', as: :transporters
put '/transporters', to: 'shippers#service_provider_list'
post '/transporters', to: 'shippers#service_provider_list'
patch '/transporters', to: 'shippers#service_provider_list'
delete '/transporters', to: 'shippers#service_provider_list'

# Dashboard controller with all HTTP verbs
get '/performance_rating', to: 'dashboard#performance_rating', as: :performance_rating
put '/performance_rating', to: 'dashboard#performance_rating'
post '/performance_rating', to: 'dashboard#performance_rating'
patch '/performance_rating', to: 'dashboard#performance_rating'
delete '/performance_rating', to: 'dashboard#performance_rating'

# Inbound SMS controller with all HTTP verbs
get '/sms/inbound/:key', to: 'inbound_sms#inbound', as: :inbound_sms
put '/sms/inbound/:key', to: 'inbound_sms#inbound'
post '/sms/inbound/:key', to: 'inbound_sms#inbound'
patch '/sms/inbound/:key', to: 'inbound_sms#inbound'
delete '/sms/inbound/:key', to: 'inbound_sms#inbound'

# Notification Subscriptions controller with all HTTP verbs
get '/update_subscription_table', to: 'notification_subscriptions#update_subscription_table', as: :update_subscription_table
put '/update_subscription_table', to: 'notification_subscriptions#update_subscription_table'
post '/update_subscription_table', to: 'notification_subscriptions#update_subscription_table'
patch '/update_subscription_table', to: 'notification_subscriptions#update_subscription_table'
delete '/update_subscription_table', to: 'notification_subscriptions#update_subscription_table'

# Update users notification attributes with all HTTP verbs
get '/update_users_notifcation_attributes', to: 'notification_subscriptions#update_users_notification_attributes', as: :update_users_notification_attributes
put '/update_users_notifcation_attributes', to: 'notification_subscriptions#update_users_notification_attributes'
post '/update_users_notifcation_attributes', to: 'notification_subscriptions#update_users_notification_attributes'
patch '/update_users_notifcation_attributes', to: 'notification_subscriptions#update_users_notification_attributes'
delete '/update_users_notifcation_attributes', to: 'notification_subscriptions#update_users_notification_attributes'

# Auto-complete routes
#need to check this route it's throwing error
# get ':controller/auto_complete_for_\S+', to: '#index', as: :auto_complete
# get '/:controller/auto_complete_for_\S+', to: '#index', as: :auto_complete
# get '/:controller/auto_complete_for_:any_str', to: '#index', as: :auto_complete



# Reports controller with all HTTP verbs
get 'vehicle_time_utilization_report', to: 'reports#vehicle_time_utilization_report', as: :vehicle_time_utilization_report
put 'vehicle_time_utilization_report', to: 'reports#vehicle_time_utilization_report'
post 'vehicle_time_utilization_report', to: 'reports#vehicle_time_utilization_report'
patch 'vehicle_time_utilization_report', to: 'reports#vehicle_time_utilization_report'
delete 'vehicle_time_utilization_report', to: 'reports#vehicle_time_utilization_report'

get 'vehicle_time_utilization_report_list', to: 'reports#vehicle_time_utilization_report_list', as: :vehicle_time_utilization_report_list
put 'vehicle_time_utilization_report_list', to: 'reports#vehicle_time_utilization_report_list'
post 'vehicle_time_utilization_report_list', to: 'reports#vehicle_time_utilization_report_list'
patch 'vehicle_time_utilization_report_list', to: 'reports#vehicle_time_utilization_report_list'
delete 'vehicle_time_utilization_report_list', to: 'reports#vehicle_time_utilization_report_list'

get '/reports/consignment_content_report', to: 'reports#consignment_content_report', as: :consignment_content_report
put '/reports/consignment_content_report', to: 'reports#consignment_content_report'
post '/reports/consignment_content_report', to: 'reports#consignment_content_report'
patch '/reports/consignment_content_report', to: 'reports#consignment_content_report'
delete '/reports/consignment_content_report', to: 'reports#consignment_content_report'

get '/reports/vehicle_distance_utilization_report', to: 'reports#vehicle_distance_utilization_report', as: :vehicle_distance_utilization_report
put '/reports/vehicle_distance_utilization_report', to: 'reports#vehicle_distance_utilization_report'
post '/reports/vehicle_distance_utilization_report', to: 'reports#vehicle_distance_utilization_report'
patch '/reports/vehicle_distance_utilization_report', to: 'reports#vehicle_distance_utilization_report'
delete '/reports/vehicle_distance_utilization_report', to: 'reports#vehicle_distance_utilization_report'

get '/reports/vehicle_distance_utilization_report_challan_list', to: 'reports#vehicle_distance_utilization_report_challan_list', as: :vehicle_distance_utilization_report_challan_list
put '/reports/vehicle_distance_utilization_report_challan_list', to: 'reports#vehicle_distance_utilization_report_challan_list'
post '/reports/vehicle_distance_utilization_report_challan_list', to: 'reports#vehicle_distance_utilization_report_challan_list'
patch '/reports/vehicle_distance_utilization_report_challan_list', to: 'reports#vehicle_distance_utilization_report_challan_list'
delete '/reports/vehicle_distance_utilization_report_challan_list', to: 'reports#vehicle_distance_utilization_report_challan_list'

# Integration routes
post '/integration/users/authenticate', to: 'integration/users#authenticate', as: :authenticate_token_integration_users

post '/integration/analytics/consignments/list', to: 'integration/analytics/consignments#list', as: :integration_analytics_consignment_list
get '/integration/analytics/consignments/list', to: 'integration/analytics/consignments#list'

post '/integration/analytics/challans/list', to: 'integration/analytics/challans#list', as: :integration_analytics_challans_list
get '/integration/analytics/challans/list', to: 'integration/analytics/challans#list'

post '/integration/analytics/invoices/list', to: 'integration/analytics/invoices#list', as: :integration_analytics_invoices_list
get '/integration/analytics/invoices/list', to: 'integration/analytics/invoices#list'

post '/integration/analytics/invoice_details/list', to: 'integration/analytics/invoice_details#list', as: :integration_analytics_invoice_details_list
get '/integration/analytics/invoice_details/list', to: 'integration/analytics/invoice_details#list'

post '/integration/analytics/analytics/sweep', to: 'integration/analytics/analytics#sweep', as: :integration_analytics_analytics_sweep

# Mobile2 routes
get '/mobile2/new_with_captcha', to: 'mobile2/sessions#new_with_captcha', as: :mobile2_new_with_captcha
put '/mobile2/new_with_captcha', to: 'mobile2/sessions#new_with_captcha'
post '/mobile2/new_with_captcha', to: 'mobile2/sessions#new_with_captcha'
patch '/mobile2/new_with_captcha', to: 'mobile2/sessions#new_with_captcha'
delete '/mobile2/new_with_captcha', to: 'mobile2/sessions#new_with_captcha'

get '/mobile2/download_apks', to: 'mobile2/sessions#download_apks', as: :mobile2_download_apks
put '/mobile2/download_apks', to: 'mobile2/sessions#download_apks'
post '/mobile2/download_apks', to: 'mobile2/sessions#download_apks'
patch '/mobile2/download_apks', to: 'mobile2/sessions#download_apks'
delete '/mobile2/download_apks', to: 'mobile2/sessions#download_apks'

get '/mobile2/login', to: 'mobile2/sessions#login', as: :mobile2_login
put '/mobile2/login', to: 'mobile2/sessions#login'
post '/mobile2/login', to: 'mobile2/sessions#login'
patch '/mobile2/login', to: 'mobile2/sessions#login'
delete '/mobile2/login', to: 'mobile2/sessions#login'

get '/mobile2/logout', to: 'mobile2/sessions#destroy', as: :mobile2_logout
put '/mobile2/logout', to: 'mobile2/sessions#destroy'
post '/mobile2/logout', to: 'mobile2/sessions#destroy'
patch '/mobile2/logout', to: 'mobile2/sessions#destroy'
delete '/mobile2/logout', to: 'mobile2/sessions#destroy'

get '/mobile2', to: 'mobile2/sessions#new', as: :mobile2
put '/mobile2', to: 'mobile2/sessions#new'
post '/mobile2', to: 'mobile2/sessions#new'
patch '/mobile2', to: 'mobile2/sessions#new'
delete '/mobile2', to: 'mobile2/sessions#new'

get '/mobile', to: 'mobile2/sessions#new', as: :mobile
put '/mobile', to: 'mobile2/sessions#new'
post '/mobile', to: 'mobile2/sessions#new'
patch '/mobile', to: 'mobile2/sessions#new'
delete '/mobile', to: 'mobile2/sessions#new'

get '/mobile2/attachments/new', to: 'mobile2/attachments#new', as: :mobile2_attachments_new
put '/mobile2/attachments/new', to: 'mobile2/attachments#new'
post '/mobile2/attachments/new', to: 'mobile2/attachments#new'
patch '/mobile2/attachments/new', to: 'mobile2/attachments#new'
delete '/mobile2/attachments/new', to: 'mobile2/attachments#new'

get '/mobile2/attachments/create', to: 'mobile2/attachments#create', as: :mobile2_attachments_create
put '/mobile2/attachments/create', to: 'mobile2/attachments#create'
post '/mobile2/attachments/create', to: 'mobile2/attachments#create'
patch '/mobile2/attachments/create', to: 'mobile2/attachments#create'
delete '/mobile2/attachments/create', to: 'mobile2/attachments#create'

get '/mobile2/attachments/destroy', to: 'mobile2/attachments#destroy', as: :mobile2_attachments_destroy
put '/mobile2/attachments/destroy', to: 'mobile2/attachments#destroy'
post '/mobile2/attachments/destroy', to: 'mobile2/attachments#destroy'
patch '/mobile2/attachments/destroy', to: 'mobile2/attachments#destroy'
delete '/mobile2/attachments/destroy', to: 'mobile2/attachments#destroy'

get 'mobile2/sessions/acceptance', to: 'mobile2/sessions#acceptance'
put 'mobile2/sessions/acceptance', to: 'mobile2/sessions#acceptance'
post 'mobile2/sessions/acceptance', to: 'mobile2/sessions#acceptance'
patch 'mobile2/sessions/acceptance', to: 'mobile2/sessions#acceptance'
delete 'mobile2/sessions/acceptance', to: 'mobile2/sessions#acceptance'

post '/mobile2/create_with_captcha', to: 'mobile2/sessions#create_with_captcha', as: :mobile2_create_with_captcha

# Optional route, commented out
# get '/mobile2/lrs/record_delivery(/:barcode)', to: 'mobile2/lrs#record_delivery', as: :mobile2_record_delivery_lrs
# put '/mobile2/lrs/record_delivery(/:barcode)', to: 'mobile2/lrs#record_delivery'
# post '/mobile2/lrs/record_delivery(/:barcode)', to: 'mobile2/lrs#record_delivery'
# patch '/mobile2/lrs/record_delivery(/:barcode)', to: 'mobile2/lrs#record_delivery'
# delete '/mobile2/lrs/record_delivery(/:barcode)', to: 'mobile2/lrs#record_delivery'
namespace :mobile2 do
  resource :session, only: [] do
    post :secure
  end

  # Using specific HTTP verbs for dashboard route
  get '/dashboard', to: 'dashboard#index'
  put '/dashboard', to: 'dashboard#index'
  post '/dashboard', to: 'dashboard#index'
  patch '/dashboard', to: 'dashboard#index'
  delete '/dashboard', to: 'dashboard#index'

  resources :lrs do
    collection do
      get 'entry_form'
      get 'confirm_deps'
      get 'deps_lr_packages'
      get 'deps_lr_images'
      get 'entry'
      get :scan_record_pickup
      get :scan_update_pickup
      get :package_label_lr_entry
      get :package_label_display
      get :lr_entry_pod_attachments
      get :get_pod_attached_lr
      get :record_location_lr_entry
      get :check_lr_record_location
      get :consignment_lookup_form
      get :consignment_lookup
      get :consignment_record
      get :master_pack_box
      get :create_master_box_for_items
      # Assuming creation of temp_deps_images requires post
      post :temp_deps_images_create
      delete :temp_deps_image_delete
      # Using GET for load/unload trailer actions if it's for retrieval purposes
      get :remove_deps_packages
      get :load_trailer_by_package_scan
      get :unload_trailer_by_package_scan
      get :add_load_trailer_by_package_scan
      get :update_add_load_trailer_by_package_scan
      get :add_unload_trailer_by_package_scan
      get :update_add_unload_trailer_by_package_scan
      get :attach_pod
      # Updated package_label_update for better clarity
      get :package_label_update
      put :package_label_update
      post :package_label_update
      patch :package_label_update
      delete :package_label_update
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
      # Using patch for record_location_update
      patch :record_location_update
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
      get 'assign_vehicle_driver'
      get 'trip_details'
      get 'lr'
      get 'dispatch_trip_form'
      put 'dispatch_trip'
      get 'get_vehicle_number_scan'
      get 'get_lr_number_scan'
      get 'get_seal_number_by_scan'
      get 'get_seal_number2_by_scan'
      get 'lr_details'
      get :consignor_lrs_count_list
      get 'lrs_list'
      get :place_vehicle
      get 'update_event'
      get 'update_close_form'
      get 'update_close'
      get 'vehicle_arrived_event_form'
      get 'create_vehicle_arrived_event'
      get 'add_lr_dispatch_trip'
      get 'add_lr_dispatch_trip_execute'
    end

    collection do
      post 'create_trip'
      get 'get_vehicle_number'
      get 'eventable_entry_form'
      get 'record_event_form'
      put 'create_challan_procurement'
      put 'add_edit_driver'
      post 'create_lr'
      post 'attachments'
      get 'lane_service_list'
      get 'fetch_generic_trip_org_dest'
      get 'fetch_valid_lanes_for_trip_type'
      get 'add_lr_contents_to_consignment'
      get 'first_step_errors'
      # Updated these match routes to get where possible
      get 'driver_is_exist'
      put 'update_vehicle_truck_category'
    end
  end

  resources :auto_completes, only: [] do
    collection do
      get 'vehicles'
      get 'consignment_product_name'
    end
  end

  resources :inspect_vehicles do
    collection do
      get 'inspect_vehicle_list'
      get 'vehicle_check_list_detail_link'
      get 'vehicle_check_list_form'
      get 'vehicles'
      get 'get_vehicle_number_scan'
      get 'inspect_vehicle_details'
      post 'create_vehicle'
      post 'create_data_entry'
      get :add_edit_subscribed_vehicle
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
      get 'driver_is_exist'
      put 'add_edit_driver'
      get 'attach_pod_redirect'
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
      # No actions in the member block
    end
  end

  resources :dock_records do
    collection do
      put :record_dock
      get :get_vehicle_details
      # No actions in the member block
    end
  end
end
# ######## mobile2 routes end

resource :session do
  post :secure
  get :switch_session
end

namespace :mobile do
  resource :phone_geolocations, except: [:index, :show, :edit, :update, :new, :create, :destroy] do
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
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :home
    end
  end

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
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :home
    end
  end

  resources :category_codes do
    match :update_references, on: :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :template_masters, only: [:show, :create, :index, :new, :edit, :update, :destroy] do
    match :update_template_sub_types, on: :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :company_analytics_configs, only: [:edit, :update, :new, :create, :show] do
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
  resources :shipx_customers, only: [:index, :destroy, :create]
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
    match :update_subscribed_privileges, on: :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :edit_subscribed_privileges
    end
  end
  resources :companies do
    match :update_subscribed_service_categories, on: :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :edit_subscribed_service_categories
    end
  end
  resources :service_providers do
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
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
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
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
    match :search, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :bookings, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :send_sms_to_sp, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :send_email, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :closing_form, on: :member, via: [:get, :put, :post, :patch, :delete]
    match :send_email_to_sp, on: :member, via: [:get, :put, :post, :patch, :delete]
    member do
      get :by_email
      get :sp_email_form
      put :close
      get :sp_sms_form
    end
    resources :responses do
      match :process_booking_form, on: :member, via: [:get, :put, :post, :patch, :delete]
      member do
        get :book
      end
    end
  end

  resource :tasks, only: [:index] do
    match :database, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :clear_all, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :clear_transactional, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :update_search_index, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :cache_clear, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :rebuild_search_index, on: :collection, via: [:get, :put, :post, :patch, :delete]
    match :misc, on: :collection, via: [:get, :put, :post, :patch, :delete]
  end

  resources :hold_types do
    match :update_prohibit_actions, on: :collection, via: [:get, :put, :post, :patch, :delete]
    collection do
      get :get_prohibit_actions
    end
  end

  resources :extensions
end

resources :extensions, only: [:index, :destroy]
resources :extensions

resources :payment_tids, only: [:index, :destroy, :edit, :new, :create, :update] do
  match :activate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :deactivate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :default_config, on: :collection, via: [:get]
end

resources :payment_tid_relationships, only: [:index, :destroy, :create, :new]
resources :subscribed_charges

resources :payment_accounts, only: [:show, :create, :index, :new, :edit, :update] do
  match :activate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :deactivate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :event_details, on: :collection, via: [:get, :put, :post, :patch, :delete]
end

resources :ledgers, only: [:show, :create, :index, :new, :edit, :update] do
  match :activate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :deactivate, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :passbook, on: :member, via: [:get, :put, :post, :patch, :delete]
  match :dashboard, on: :collection, via: [:get, :put, :post, :patch, :delete]
  member do
    get :audits
  end
end

resources :sso, only: [] do
  match :init, on: :member, via: [:get]
  match :login, on: :member, via: [:post]
  match :mobile2, on: :member, via: [:get]
  match :metadata, on: :member, via: [:get]
  match :logout, on: :member, via: [:get, :post]
end

resources :provision_periods, only: [:index, :show] do
  member do 
    get :close_form
    put :close
    get :all_provision_details
    get :get_facilities_list
    get :get_internal_order_list
  end
end

resources :provision_details, only: [:index, :show, :edit, :update] do
  member do
    get :provision_retrigger
    get :provision_close
  end
end


# Internal Orders
resources :internal_orders, only: [:show, :index] do
  collection { get :criteria }
  member { get :contracts }
end

# Company Groups
resources :company_groups do
  collection do
    get :search
    get :ajax_new
    post :ajax_create
  end
end

# Contracts
resources :contracts do
  member do
    get :destroy_customer_lane, :edit_rates, :contract_audits, :edit_minimum_charges, :customer_lanes,
        :show_rates, :new_customer_lane, :new_fuel_charge, :dph_recompute_form, :new_revision_rating_rules,
        :new_code_for_fuel_location, :close_form, :suspend_form, :activate_form, :configure_distance, :get_all_events
    put :close, :suspend, :activate, :update_configuration
  end
  collection do
    get :fetch_live_details, :manage_contracts, :fetch_contracts
    match :search, :search_rating_rule, :inheritable_contracts_list, via: [:get, :put, :post, :patch, :delete]
  end
  resources :rating_rules do
    collection { post :multi_save }
    member do
      match :refresh_form, :update_rating_rule, :create_or_revise_rates, :revise_rate, :related_rules, :get_all_related_rules, via: [:get, :put, :post, :patch, :delete]
    end
  end
  resources :freight_charge_revisions do
    collection { match :update_contract, via: [:get, :put, :post, :patch, :delete] }
  end
end

# General Resources
resources :schedules, :distances, :checklists, only: [:index, :new, :create, :destroy] do
  collection do
    get :update_list, :create_invoice
  end
end

# Shippers
resources :shippers, only: [:edit, :update, :show] do
  member do
    match :create_available_shipper_services, :create_available_shipper_truck_categories,
           :create_shipper_service_options, :update_shipper_service_options, via: [:get, :put, :post, :patch, :delete]
    get :fetch_shipper_services, :fetch_shipper_truck_categories, :fetch_shipper_service_options, :subscribed_truck_categories, :update_shipper
    put :update_subscribed_truck_categories
  end
  resources :subscribed_services do
    member do
      get :edit_options, :product_list, :add_products, :remove_products
      post :update_products
    end
  end
  resources :products, except: [:destroy] do
    match :deactivate, via: [:get, :put, :post, :patch, :delete]
  end
  resources :allowable_excursions, :appointment_slots
end

# Supplementary Services
resources :supplementary_services, only: [] do
  collection { get :manage, :subscribed_charges }
end

# Service Orders
resources :service_orders do
  member { get :print }
end

# Service Providers
resources :service_providers, only: [:edit, :update, :show] do
  member do
    match :update_serviced_states, :update_serviced_truck_categories, :create_available_serviced_truck_categories,
           :create_available_provided_services, :update_serviced_truck_category, via: [:get, :put, :post, :patch, :delete]
    get :serviced_states, :serviced_truck_categories_index, :serviced_truck_categories, :fetch_provided_services,
        :fetch_provider_service_options, :fetch_serviced_truck_categories, :update_service_provider,
        :configure_serviced_truck_category
    put :create_provider_service_options, :update_provider_service_options
  end
  resources :regions, except: [:index, :show] do
    member do
      post :add_region_details
      delete :delete_details
    end
  end
  resources :appointment_slots
  resources :serviced_states, only: [:show, :edit, :update] do
    member { get :edit_calendar; put :update_calendar }
  end
  resources :lanes, :lanes2 do
    collection do
      get :planner, :apply_filter, :fetch_appointment_slots, :weight_volume_details
    end
    member do
      get :stop_sequence, :audits, :active_manifests, :add_stops_for_lane, :planner_content, :schedule_index
      put :update_stop
    end
    match :update_stop_sequence, :rearrange_stop_sequence, :delete_stop_sequence, :schedule,
          :create_cluster_plans, :update_cluster_plans, :edit_lane_origin, :edit_lane_destination,
          :add_truck_transit_time_form, :add_truck_transit_time, :delete_truck_transit_time,
          :fetch_service_option_list, :lane_service_providers, :add_service_provider,
          :delete_lane_service_provider, :edit_lane_service_provider, :update_lane_service_provider,
          :create_lane_service_provider, :auto_plan_trip, via: [:get, :put, :post, :patch, :delete]
  end
  resources :gps_devices
  resources :provided_services do
    member do
      get :edit_options, :edit_calendar, :product_list, :add_products, :remove_products, :service_list_for_disable
      post :update_calendar, :update_products
      get :disable_service, :enable_service
    end
  end
  resources :invoice_reference_ranges, :customer_note_ranges, :vendor_note_ranges, except: [:show]
end

# Custom Templates
resources :custom_templates, only: [:show, :create, :index, :new, :edit, :update, :destroy] do
  match :update_template_sub_types, :update_companies_names, via: [:get, :put, :post, :patch, :delete]
end

# Fuel Locations
resources :fuel_locations, only: [:show, :create, :index, :new, :edit, :update, :destroy]

# Additional Ref Configs
resources :additional_ref_configs, only: [:create, :index, :new, :edit, :update, :destroy] do
  match :update_companies_names, via: [:get]
end

# Tags
resources :tags, only: [:create, :index, :new, :edit, :update, :destroy]

# Tag Relationships
resources :tag_relationships, only: [] do
  match :tag, :untag, via: [:put]
end

# Additional Refs
resources :additional_refs, only: [] do
  match :edit_ref, via: [:get]
  match :update_ref, via: [:post]
end

# Custom Privileges
resources :custom_privileges, only: [:index, :new, :destroy, :create]

# Import Translations
resources :import_translations do
  member do
    match :add_detail, :update_detail, :delete_detail, via: [:get, :put, :post, :patch, :delete]
    get :new_detail, :edit_detail
  end
end

# Category Codes
resources :category_codes do
  match :update_references, via: [:get, :put, :post, :patch, :delete]
end

# Partners
resources :partners, controller: "partners/partners" do
  collection do
    match :search, :create2, :create_new_company, :create_new_branch, :create_with_service,
           :transporters, :subscribed_vendors, :subscribe_vendor_form, :subscribe_vendor,
           :unsubscribe_vendor_form, :unsubscribe_vendor, :subscribed_customers, :add_customer_to_branch_form,
           :add_customer_to_branch, via: [:get, :put, :post, :patch, :delete]
    get :ajax_new, :ajax_new_with_service, :subscribed_vehicle_types, :create_product_item,
        :advanced_search, :execute_advanced_search, :get_company_details, :get_facility_details
  end
  member do
    get :add_primary_vendor
    match :update_primary_vendor, via: [:get, :put, :post, :patch, :delete]
  end
  resources :invoice_facility_groups, controller: "partners/invoice_facility_groups", except: [:index, :show]
  resources :facilities, controller: "partners/facilities", except: [:index] do
    member { get :ajax_edit }
    resources :users, controller: "partners/users" do
      resources :subscribed_facilities, controller: "partners/subscribed_facilities", only: [:new, :create, :destroy]
    end
    resources :subscribed_users, controller: "partners/subscribed_users"
  end
end

# Facilities Routes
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

  # Nested resources within facilities
  resources :customer_note_ranges, except: [:show]
  resources :vendor_note_ranges, except: [:show]
  resources :invoice_reference_ranges, except: [:show]
end

# LR Ranges Routes
resources :lr_ranges, except: [:show] do
  member do
    get :disable_or_enable
    get :audits
  end
  collection do
    get :number_exist_in_the_range
<<<<<<< HEAD
  end
end
# Define a concern for resources with common routes
concern :disableable do
  member do
    get :disable_or_enable
  end
end

# Apply the concern to resources that share the common route
resources :manifest_ranges, except: [:show], concerns: :disableable
resources :pickup_request_ranges, except: [:show], concerns: :disableable
resources :invoice_reference_ranges, except: [:show], concerns: :disableable
resources :customer_code_ranges, except: [:show], concerns: :disableable
resources :vendor_code_ranges, except: [:show], concerns: :disableable
resources :customer_note_ranges, except: [:show], concerns: :disableable
resources :vendor_note_ranges, except: [:show], concerns: :disableable
resources :custom_ranges, except: [:show], concerns: :disableable

# Handle specific routes for seal_ranges
resources :seal_ranges, except: [:show] do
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
  collection do
    get :get_hold_types
    get :get_task_types
    get :get_facility_types
  end
=======
  end
end
# Define a concern for resources with common routes
concern :disableable do
  member do
    get :disable_or_enable
  end
end

# Apply the concern to resources that share the common route
resources :manifest_ranges, except: [:show], concerns: :disableable
resources :pickup_request_ranges, except: [:show], concerns: :disableable
resources :invoice_reference_ranges, except: [:show], concerns: :disableable
resources :customer_code_ranges, except: [:show], concerns: :disableable
resources :vendor_code_ranges, except: [:show], concerns: :disableable
resources :customer_note_ranges, except: [:show], concerns: :disableable
resources :vendor_note_ranges, except: [:show], concerns: :disableable
resources :custom_ranges, except: [:show], concerns: :disableable

# Handle specific routes for seal_ranges
resources :seal_ranges, except: [:show] do
  member do
    get :disable_or_enable
  end
  collection do
    get :number_exist_in_the_range
  end
end

resources :conditions, only: [:create, :new, :edit, :destroy] do
>>>>>>> 7c4ac85... modified the whole route file because it uses match keyword, and match keyword is not usable in rails 5 , so changed it according to rails 5
  member do
    post :update
  end
end
<<<<<<< HEAD
 


# Custom routes for LR Ranges
get '/lr_ranges/fetch_provided_service', to: 'lr_ranges#fetch_provided_service', as: :fetch_provided_service_for_lr_range
match '/lr_ranges/generate_utilization_report', to: 'lr_ranges#generate_utilization_report', as: :generate_utilization_report_for_lr_range, via: [:get, :post]
match '/lr_ranges/generate_utilization_report_form', to: 'lr_ranges#generate_utilization_report_form', as: :generate_utilization_report_for_lr_range_form, via: [:get, :post]

# Custom routes for Seal Ranges
match '/seal_ranges/generate_utilization_report_form', to: 'seal_ranges#generate_utilization_report_form', as: :generate_utilization_report_for_seal_range_form, via: [:get, :post]
match '/seal_ranges/generate_utilization_report', to: 'seal_ranges#generate_utilization_report', as: :generate_utilization_report_for_seal_range, via: [:get, :post]

# Standard resource routes
resources :manifest_ranges, except: [:show]
resources :customer_code_ranges, except: [:show]
resources :vendor_code_ranges, except: [:show]
resources :customer_note_ranges, except: [:show]
resources :vendor_note_ranges, except: [:show]
resources :locations
resources :zones, only: [:index, :new, :create, :destroy]
resources :location_size_codes, except: [:show]
resources :monthly_targets, except: [:show]
resources :putaway_preferences

# Requests routes
resources :requests do
  member do
    post :cancel
    get :cancel_form
  end
end

=======

resources :task_rules, only: [:create, :new, :edit, :destroy] do
  collection do
    get :get_hold_types
    get :get_task_types
    get :get_facility_types
  end
  member do
    post :update
  end
end
 


# Custom routes for LR Ranges
get '/lr_ranges/fetch_provided_service', to: 'lr_ranges#fetch_provided_service', as: :fetch_provided_service_for_lr_range
match '/lr_ranges/generate_utilization_report', to: 'lr_ranges#generate_utilization_report', as: :generate_utilization_report_for_lr_range, via: [:get, :post]
match '/lr_ranges/generate_utilization_report_form', to: 'lr_ranges#generate_utilization_report_form', as: :generate_utilization_report_for_lr_range_form, via: [:get, :post]

# Custom routes for Seal Ranges
match '/seal_ranges/generate_utilization_report_form', to: 'seal_ranges#generate_utilization_report_form', as: :generate_utilization_report_for_seal_range_form, via: [:get, :post]
match '/seal_ranges/generate_utilization_report', to: 'seal_ranges#generate_utilization_report', as: :generate_utilization_report_for_seal_range, via: [:get, :post]

# Standard resource routes
resources :manifest_ranges, except: [:show]
resources :customer_code_ranges, except: [:show]
resources :vendor_code_ranges, except: [:show]
resources :customer_note_ranges, except: [:show]
resources :vendor_note_ranges, except: [:show]
resources :locations
resources :zones, only: [:index, :new, :create, :destroy]
resources :location_size_codes, except: [:show]
resources :monthly_targets, except: [:show]
resources :putaway_preferences

# Requests routes
resources :requests do
  member do
    post :cancel
    get :cancel_form
  end
end

>>>>>>> 7c4ac85... modified the whole route file because it uses match keyword, and match keyword is not usable in rails 5 , so changed it according to rails 5
# RfpHeaders routes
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

# ProposalRequests routes
resources :proposal_requests do
  collection do
    get :respondable_requests
    get :initiated_requests
    match :initiated_bookings, via: [:get, :post]
    match :search, via: [:get, :post]
    match :initiated_bookings_search, via: [:get, :post]
    match :search_respondable, via: [:get, :post]
    match :close_popup, via: [:get, :post]
    match :bookings, via: [:get, :post]
  end
  member do
    match :set_distance, via: [:get, :post]
    match :send_sms_to_sp, via: [:get, :post]
    match :done, via: [:get, :post]
    match :delete_content, via: [:get, :post]
    match :send_email, via: [:get, :post]
    match :update_contents, via: [:get, :post]
    get :edit_contents
    get :by_email
    get :reprocure
    get :sp_sms_form
    put :send_requests
  end
  resources :audits, only: [:index]
  resources :responses do
    collection do
      match :compare, via: [:get, :post]
      match :create_refined_response, via: [:get, :post]
      match :reject_booked_responses, via: [:put]
      get :refine
      post :multi_freight_charge_entry
    end
    member do
      match :process_booking_form, via: [:get, :post]
      match :confirm_booking, via: [:get, :post]
      match :done, via: [:get, :post]
      match :book, via: [:get, :post]
      match :reject, via: [:put]
      match :decline, via: [:put]
      match :send_after_review, via: [:get, :post]
    end
    collection do
      post :add_service_provider
    end
  end
end

  # MarketVehicleAuths routes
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

  # SavedSearches routes
  resources :saved_searches, only: [:new, :create, :destroy] do
    member do
      get :search_count
    end
  end

  # SavedReports routes
  resources :saved_reports do
    collection do
      # Use specific HTTP verbs for update_report
      get :update_report
      put :update_report
      post :update_report
      patch :update_report
      delete :update_report
    end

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
  # Events Routes
  resources :events, only: [:new, :create] do
    member do
      get :notification_audits
      get :get_event_facilities
    end
  end

  # Attachments Routes
  resources :attachments, except: [:show, :index] do
    collection do
      get :sp_new
      post :sp_create
      get :verify_attachment
    end

    member do
      get :modify_verification_status
      get :view_verification_status
    end
  end

  # Custom Route for Fetching Attachment Events
  get 'attachment_events/:id', to: 'attachments#fetch_attachment_event', as: 'attachment_events'

  # File Uploads Routes
  resources :file_uploads, only: [:new, :create, :index] do
    collection do
      get :translation_templates
      get :event_details
    end

    member do
      get :get_all_events
    end
  end

  # Users Routes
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
      put :change_expired_password
      put :secure_change_password
      # Remove deprecated `match` for specific actions
      put :update_subscriptions
      put :update_tasks_subscriptions
      put :update_groups_subscriptions
      put :update_tags_subscriptions
    end
  end

  # DEPS Incidents Routes
  resources :deps_incidents, only: [:dashboard, :show] do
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

  # Pods Routes
  resources :pods, only: [:index] do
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

  # Quotes Routes
  resources :quotes do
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
      get :search
      get :bookings_search
      get :close_popup
      get :bookings
      get :dashboard
      get :challans
      get :booking_responses_search
    end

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
      put :set_distance
      put :send_sms_to_sp
      put :send_email_to_sh
      put :confirm
      delete :delete_content
      put :update_contents
      put :addons
      put :update_payment_mode
      put :update_reference_number
      put :update_shipper_detail
      put :update_service_option
      put :update_consignor_detail
      put :update_consignee_detail
      put :update_ready_for_pickup_date
    end

    resources :audits, only: [:index]

    resources :responses do
      collection do
        get :refine
        get :procurement_request_multiple_vendor
        get :compare
        post :create_refined_response
        post :save
      end

      member do
        get :response_new_show
        get :process_booking_form
        get :confirm_booking
        get :done
        get :book
        get :print
        get :direct_book
      end
    end

    resources :lrs do
      collection do
        get :assign_vehicle
        post :update_vehicle
        get :record_event
        get :new_lrs
        post :create_lrs
        get :event_update
      end

      member do
        get :attach_doc
        get :record_pickup
        get :record_pod
        get :cancel_draft_lr
        put :pod_update
        put :doc_update
        put :pickup_update
      end
    end
  end

 # Pickup Requests Routes
 resources :pickup_requests, only: [:new, :create, :show] do
  member do
    get :cancel_form
    get :edit_reference_number
    get :show_comparison_of_charges
    put :procure
    delete :procure
    put :cancel
    delete :cancel
    put :update_reference_number
    delete :update_reference_number
  end

  collection do
    get :load_shipper_details
  end
end

# Cities Routes
resources :cities, except: [:destroy] do
  collection do
    get :home
    get :city_aliases
    get :new_alias
    post :add_alias
    get :search
  end

  member do
    get :edit_alias
    put :update_alias
    delete :delete_alias
  end
end

# Pin Codes Routes
resources :pin_codes, except: [:destroy] do
  collection do
    get :home
    get :search
  end
end

# Messages Routes
resources :messages do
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
    match :task, via: [:get, :put, :post, :patch, :delete]
    match :remote_task_update, via: [:get, :put, :post, :patch, :delete]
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
    # Custom collection routes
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
      get :buy_side_rate_inquiry_form
      post :buy_side_rate_inquiry
      post :validate_vendor
      get :add_consignment_contents
      get :fetch_transit_time_of_service_form
      get :transit_time_of_service
      get :get_reason_codes
    end
  
    # Custom member routes
    member do
      get :deps_incident_form
      post :deps_incident
      get :trigger_eway_bill_validation
      get :trigger_eway_bill_for_single_ci
      get :refresh_ewb_ownership
      get :print_picklist
      get :print_pods
      get :edit_eta
      get :attach_doc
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
  
    # Custom member routes with various HTTP verbs
    get :exempt_eway_bill_process, on: :member
    put :exempt_eway_bill_process, on: :member
    post :exempt_eway_bill_process, on: :member
    patch :exempt_eway_bill_process, on: :member
    delete :exempt_eway_bill_process, on: :member
  
    get :submit_exemption, on: :member
    put :submit_exemption, on: :member
    post :submit_exemption, on: :member
    patch :submit_exemption, on: :member
    delete :submit_exemption, on: :member
  
    get :consignment_invoice_exempt_eway_bill, on: :member
    put :consignment_invoice_exempt_eway_bill, on: :member
    post :consignment_invoice_exempt_eway_bill, on: :member
    patch :consignment_invoice_exempt_eway_bill, on: :member
    delete :consignment_invoice_exempt_eway_bill, on: :member
  
    get :update_exemption_for_eway_bill, on: :member
    put :update_exemption_for_eway_bill, on: :member
    post :update_exemption_for_eway_bill, on: :member
    patch :update_exemption_for_eway_bill, on: :member
    delete :update_exemption_for_eway_bill, on: :member
  
    get :consignment_invoice_undo_exempt_eway_bill, on: :member
    put :consignment_invoice_undo_exempt_eway_bill, on: :member
    post :consignment_invoice_undo_exempt_eway_bill, on: :member
    patch :consignment_invoice_undo_exempt_eway_bill, on: :member
    delete :consignment_invoice_undo_exempt_eway_bill, on: :member
  
    get :undo_exempt_eway_bill, on: :member
    put :undo_exempt_eway_bill, on: :member
    post :undo_exempt_eway_bill, on: :member
    patch :undo_exempt_eway_bill, on: :member
    delete :undo_exempt_eway_bill, on: :member
  
    get :edit_consignor_details, on: :member
    put :edit_consignor_details, on: :member
    post :edit_consignor_details, on: :member
    patch :edit_consignor_details, on: :member
    delete :edit_consignor_details, on: :member
  
    get :update_consignor_details, on: :member
    put :update_consignor_details, on: :member
    post :update_consignor_details, on: :member
    patch :update_consignor_details, on: :member
    delete :update_consignor_details, on: :member
  
    get :edit_consignee_detail, on: :member
    put :edit_consignee_detail, on: :member
    post :edit_consignee_detail, on: :member
    patch :edit_consignee_detail, on: :member
    delete :edit_consignee_detail, on: :member
  
    get :update_consignee_detail, on: :member
    put :update_consignee_detail, on: :member
    post :update_consignee_detail, on: :member
    patch :update_consignee_detail, on: :member
    delete :update_consignee_detail, on: :member
  
    get :edit_products_in_confirm, on: :member
    put :edit_products_in_confirm, on: :member
    post :edit_products_in_confirm, on: :member
    patch :edit_products_in_confirm, on: :member
    delete :edit_products_in_confirm, on: :member
  
    get :update_products_in_confirm, on: :member
    put :update_products_in_confirm, on: :member
    post :update_products_in_confirm, on: :member
    patch :update_products_in_confirm, on: :member
    delete :update_products_in_confirm, on: :member
  
    get :delete_barcoded_item, on: :member
    put :delete_barcoded_item, on: :member
    post :delete_barcoded_item, on: :member
    patch :delete_barcoded_item, on: :member
    delete :delete_barcoded_item, on: :member
  
    get :delete_package_item, on: :member
    put :delete_package_item, on: :member
    post :delete_package_item, on: :member
    patch :delete_package_item, on: :member
    delete :delete_package_item, on: :member
  
    get :delete_all_package_items, on: :member
    put :delete_all_package_items, on: :member
    post :delete_all_package_items, on: :member
    patch :delete_all_package_items, on: :member
    delete :delete_all_package_items, on: :member
  
    get :delivery_update, on: :member
    put :delivery_update, on: :member
    post :delivery_update, on: :member
    patch :delivery_update, on: :member
    delete :delivery_update, on: :member
  
    get :service_update, on: :member
    put :service_update, on: :member
    post :service_update, on: :member
    patch :service_update, on: :member
    delete :service_update, on: :member
  
    get :event_update, on: :member
    put :event_update, on: :member
    post :event_update, on: :member
    patch :event_update, on: :member
    delete :event_update, on: :member
  
    get :update_eta, on: :member
    put :update_eta, on: :member
    post :update_eta, on: :member
    patch :update_eta, on: :member
    delete :update_eta, on: :member
  
    get :delete_content, on: :member
    put :delete_content, on: :member
    post :delete_content, on: :member
    patch :delete_content, on: :member
    delete :delete_content, on: :member
  
    get :doc_update, on: :member
    put :doc_update, on: :member
    post :doc_update, on: :member
    patch :doc_update, on: :member
    delete :doc_update, on: :member
  
    # get :pickup_update2, on: :member
    get :invoice_update, on: :member
    put :invoice_update, on: :member
    post :invoice_update, on: :member
    patch :invoice_update, on: :member
    delete :invoice_update, on: :member
  
    get :cancel, on: :member
    put :cancel, on: :member
    post :cancel, on: :member
    patch :cancel, on: :member
    delete :cancel, on: :member
  
    get :pickup_update, on: :member
    put :pickup_update, on: :member
    post :pickup_update, on: :member
    patch :pickup_update, on: :member
    delete :pickup_update, on: :member
  
    get :challan_based_delivery_update, on: :member
    put :challan_based_delivery_update, on: :member
    post :challan_based_delivery_update, on: :member
    patch :challan_based_delivery_update, on: :member
    delete :challan_based_delivery_update, on: :member
  
    get :pickup_attempt, on: :member
    put :pickup_attempt, on: :member
    post :pickup_attempt, on: :member
    patch :pickup_attempt, on: :member
    delete :pickup_attempt, on: :member
  
    get :pick_details_update, on: :member
    put :pick_details_update, on: :member
    post :pick_details_update, on: :member
    patch :pick_details_update, on: :member
    delete :pick_details_update, on: :member
  
    get :create_facility_pair, on: :member
    put :create_facility_pair, on: :member
    post :create_facility_pair, on: :member
    patch :create_facility_pair, on: :member
    delete :create_facility_pair, on: :member
  
    get :update_barcoded_items, on: :member
    put :update_barcoded_items, on: :member
    post :update_barcoded_items, on: :member
    patch :update_barcoded_items, on: :member
    delete :update_barcoded_items, on: :member
  
    get :add_package_item, on: :member
    put :add_package_item, on: :member
    post :add_package_item, on: :member
    patch :add_package_item, on: :member
    delete :add_package_item, on: :member
  
    get :get_package_label_print_layout, on: :member
    put :get_package_label_print_layout, on: :member
    post :get_package_label_print_layout, on: :member
    patch :get_package_label_print_layout, on: :member
    delete :get_package_label_print_layout, on: :member
  
    get :create_package_item, on: :member
    put :create_package_item, on: :member
    post :create_package_item, on: :member
    patch :create_package_item, on: :member
    delete :create_package_item, on: :member
  
    get :add_multiple_package_items, on: :member
    put :add_multiple_package_items, on: :member
    post :add_multiple_package_items, on: :member
    patch :add_multiple_package_items, on: :member
    delete :add_multiple_package_items, on: :member
  
    get :create_multiple_package_items, on: :member
    put :create_multiple_package_items, on: :member
    post :create_multiple_package_items, on: :member
    patch :create_multiple_package_items, on: :member
    delete :create_multiple_package_items, on: :member
  
    get :unpick, on: :member
    put :unpick, on: :member
    post :unpick, on: :member
    patch :unpick, on: :member
    delete :unpick, on: :member
  
    get :update_edited_consignment, on: :member
    put :update_edited_consignment, on: :member
    post :update_edited_consignment, on: :member
    patch :update_edited_consignment, on: :member
    delete :update_edited_consignment, on: :member
  
    get :confirm_lr, on: :member
    put :confirm_lr, on: :member
    post :confirm_lr, on: :member
    patch :confirm_lr, on: :member
    delete :confirm_lr, on: :member
  
    get :confirm_lr_new, on: :member
    put :confirm_lr_new, on: :member
    post :confirm_lr_new, on: :member
    patch :confirm_lr_new, on: :member
    delete :confirm_lr_new, on: :member
  
    get :new_additional_lr, on: :member
    put :new_additional_lr, on: :member
    post :new_additional_lr, on: :member
    patch :new_additional_lr, on: :member
    delete :new_additional_lr, on: :member
  
    get :create_additional_lr, on: :member
    put :create_additional_lr, on: :member
    post :create_additional_lr, on: :member
    patch :create_additional_lr, on: :member
    delete :create_additional_lr, on: :member
  
    get :move_delivery_orders, on: :member
    put :move_delivery_orders, on: :member
    post :move_delivery_orders, on: :member
    patch :move_delivery_orders, on: :member
    delete :move_delivery_orders, on: :member
  
    get :invoice_update_in_ci, on: :member
    put :invoice_update_in_ci, on: :member
    post :invoice_update_in_ci, on: :member
    patch :invoice_update_in_ci, on: :member
    delete :invoice_update_in_ci, on: :member
  
    get :do_number_update_in_ci, on: :member
    put :do_number_update_in_ci, on: :member
    post :do_number_update_in_ci, on: :member
    patch :do_number_update_in_ci, on: :member
    delete :do_number_update_in_ci, on: :member
  
    get :update_shipper, on: :member
    put :update_shipper, on: :member
    post :update_shipper, on: :member
    patch :update_shipper, on: :member
    delete :update_shipper, on: :member
  
    get :update_consignment_type, on: :member
    put :update_consignment_type, on: :member
    post :update_consignment_type, on: :member
    patch :update_consignment_type, on: :member
    delete :update_consignment_type, on: :member
  
    get :close, on: :member
    put :close, on: :member
    post :close, on: :member
    patch :close, on: :member
    delete :close, on: :member
  
    get :return_update, on: :member
    put :return_update, on: :member
    post :return_update, on: :member
    patch :return_update, on: :member
    delete :return_update, on: :member
  
    get :confirm_split_lr, on: :member
    put :confirm_split_lr, on: :member
    post :confirm_split_lr, on: :member
    patch :confirm_split_lr, on: :member
    delete :confirm_split_lr, on: :member
  
    get :confirm_remove_dos, on: :member
    put :confirm_remove_dos, on: :member
    post :confirm_remove_dos, on: :member
    patch :confirm_remove_dos, on: :member
    delete :confirm_remove_dos, on: :member
  
    get :split, on: :member
    put :split, on: :member
    post :split, on: :member
    patch :split, on: :member
    delete :split, on: :member
  
    get :consolidate, on: :member
    put :consolidate, on: :member
    post :consolidate, on: :member
    patch :consolidate, on: :member
    delete :consolidate, on: :member
  
    get :consolidate_draft_lrs, on: :member
    put :consolidate_draft_lrs, on: :member
    post :consolidate_draft_lrs, on: :member
    patch :consolidate_draft_lrs, on: :member
    delete :consolidate_draft_lrs, on: :member
  
    get :request_rto, on: :member
    put :request_rto, on: :member
    post :request_rto, on: :member
    patch :request_rto, on: :member
    delete :request_rto, on: :member
  
    get :edit_delivery_or_dispatch_date, on: :member
    put :edit_delivery_or_dispatch_date, on: :member
    post :edit_delivery_or_dispatch_date, on: :member
    patch :edit_delivery_or_dispatch_date, on: :member
    delete :edit_delivery_or_dispatch_date, on: :member
  
    get :update_delivery_or_dispatch_date, on: :member
    put :update_delivery_or_dispatch_date, on: :member
    post :update_delivery_or_dispatch_date, on: :member
    patch :update_delivery_or_dispatch_date, on: :member
    delete :update_delivery_or_dispatch_date, on: :member
  
    get :edit_delay_reason, on: :member
    put :edit_delay_reason, on: :member
    post :edit_delay_reason, on: :member
    patch :edit_delay_reason, on: :member
    delete :edit_delay_reason, on: :member
  
    get :update_delay_reason, on: :member
    put :update_delay_reason, on: :member
    post :update_delay_reason, on: :member
    patch :update_delay_reason, on: :member
    delete :update_delay_reason, on: :member
  
    get :remove_last_mile_child_lr, on: :member
    put :remove_last_mile_child_lr, on: :member
    post :remove_last_mile_child_lr, on: :member
    patch :remove_last_mile_child_lr, on: :member
    delete :remove_last_mile_child_lr, on: :member
  
    get :edit_lr_number, on: :member
    put :edit_lr_number, on: :member
    post :edit_lr_number, on: :member
    patch :edit_lr_number, on: :member
    delete :edit_lr_number, on: :member
  
    get :update_lr_number, on: :member
    put :update_lr_number, on: :member
    post :update_lr_number, on: :member
    patch :update_lr_number, on: :member
    delete :update_lr_number, on: :member
  
    get :edit_notes, on: :member
    put :edit_notes, on: :member
    post :edit_notes, on: :member
    patch :edit_notes, on: :member
    delete :edit_notes, on: :member
  
    get :update_notes, on: :member
    put :update_notes, on: :member
    post :update_notes, on: :member
    patch :update_notes, on: :member
    delete :update_notes, on: :member
  
    get :edit_tracking_mobile_number, on: :member
    put :edit_tracking_mobile_number, on: :member
    post :edit_tracking_mobile_number, on: :member
    patch :edit_tracking_mobile_number, on: :member
    delete :edit_tracking_mobile_number, on: :member
  
    get :update_tracking_mobile_number, on: :member
    put :update_tracking_mobile_number, on: :member
    post :update_tracking_mobile_number, on: :member
    patch :update_tracking_mobile_number, on: :member
    delete :update_tracking_mobile_number, on: :member
  
    get :map, on: :member
    put :map, on: :member
    post :map, on: :member
    patch :map, on: :member
    delete :map, on: :member
  
    get :email, on: :member
    put :email, on: :member
    post :email, on: :member
    patch :email, on: :member
    delete :email, on: :member
  
    get :email_form, on: :member
    put :email_form, on: :member
    post :email_form, on: :member
    patch :email_form, on: :member
    delete :email_form, on: :member
  
    get :edit_consignment_description, on: :member
    put :edit_consignment_description, on: :member
    post :edit_consignment_description, on: :member
    patch :edit_consignment_description, on: :member
    delete :edit_consignment_description, on: :member
  
    get :update_consignment_description, on: :member
    put :update_consignment_description, on: :member
    post :update_consignment_description, on: :member
    patch :update_consignment_description, on: :member
    delete :update_consignment_description, on: :member
  
    get :nullify_master_package_labels_for_all_package_items, on: :member
    put :nullify_master_package_labels_for_all_package_items, on: :member
    post :nullify_master_package_labels_for_all_package_items, on: :member
    patch :nullify_master_package_labels_for_all_package_items, on: :member
    delete :nullify_master_package_labels_for_all_package_items, on: :member
  
    get :remove_cod_form, on: :member
    put :remove_cod_form, on: :member
    post :remove_cod_form, on: :member
  
    get :remove_cod, on: :member
    put :remove_cod, on: :member
    post :remove_cod, on: :member
  
    get :feedback_details, on: :member
  
    get :edit_branch_form, on: :member
    put :edit_branch_form, on: :member
    post :edit_branch_form, on: :member
    patch :edit_branch_form, on: :member
    delete :edit_branch_form, on: :member
  
    get :update_branch, on: :member
    put :update_branch, on: :member
    post :update_branch, on: :member
    patch :update_branch, on: :member
    delete :update_branch, on: :member
  
    get :print_labels, on: :member
    put :print_labels, on: :member
    post :print_labels, on: :member
    patch :print_labels, on: :member
    delete :print_labels, on: :member
  
    get :update_consignment_risk_at, on: :member
    put :update_consignment_risk_at, on: :member
    post :update_consignment_risk_at, on: :member
    patch :update_consignment_risk_at, on: :member
    delete :update_consignment_risk_at, on: :member
  end
  

# Routes for package labels
get '/generate_package_labels', to: 'consignments#package_labels', as: :generate_package_labels
post '/generate_package_labels', to: 'consignments#package_labels'

# Routes for attachment events
# same route already generated needs to check this route
# get 'attachment_events/:id', to: 'attachments#fetch_attachment_event', as: 'attachment_events'

resources :manifests, except: [:destroy] do
  collection do
    get :challan_search
    get :challans
    get :list_challan_search
    get :list_challans
    get :search
    get :get_manifest_service_option
    get :get_dock_list
    get :vehicle_orders
    get :weight_volume_details
    get :load_truck_lists_for_lane
  end

  member do
    get :remove_lr
    get :vhc
    get :procure
    get :route_plan
    get :skip_stops
    get :cancel
    get :sort
    get :add_lrs
    get :schedule
    get :remove_lrs
    get :record_dock_form
    get :record_dock
    get :email_trip_lr
    get :email_trip_form
    get :email_submanifest_form
    get :email_submanifest_lrs
    get :generate_last_mile_transport_order
    get :add_lrs_after_dispatch
    get :send_push_notification_to_android_app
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
    get :fetch_ba_list
    get :draft_lrs
    get :get_deps_incidents
    get :get_temp_deps_summary
    get :confirm_draft_lrs
    get :google_trip_distance
    get :vehicle_track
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
    get :edit_trip_typeattachment_events
    get :edit_eta
    patch :update_eta
    get :edit_payment_mode
    patch :update_payment_mode
    get :manual_lr_number_entry
    patch :new_stops_to_trip
    patch :add_stops_to_trip
    get :create_challan_for_transloading_trip
    get :new_transloading_trip_form
    get :show_all_sub_manifests
    patch :create_transloading_trip
    get :reload_unloaded_lr
    patch :reload_unloaded_lr_into_same_trip
    get :direct_delivery_form
    get :mark_as_direct_delivery
    get :cancel_direct_delivery
    get :lrs_list_to_add_after_dispatch
    get :edit_notification_message
    get :get_all_events
  end
end


Rails.application.routes.draw do
  resources :payments do
    collection do
      match :dashboard, via: [:get, :put, :post, :patch, :delete]
    end
  end

  resources :charges, only: [:index, :destroy] do
    collection do
      match :multi_edit, via: [:get, :put, :post, :patch, :delete]
      match :multi_update, via: [:get, :put, :post, :patch, :delete]
      match :recompute, via: [:get, :put, :post, :patch, :delete]
      match :reallocate_costs, via: [:get, :put, :post, :patch, :delete]
      match :multi_show, via: [:get, :put, :post, :patch, :delete]
      match :new_advance_paid, via: [:get, :put, :post, :patch, :delete]
      match :update_advance_paid, via: [:get, :put, :post, :patch, :delete]
      match :deactivate_advance_paid, via: [:get, :put, :post, :patch, :delete]
      match :cancel_paid_payment, via: [:get, :put, :post, :patch, :delete]
      match :print_advance_paid, via: [:get, :put, :post, :patch, :delete]
      match :update_chargeable_transport_order_extension, via: [:get, :put, :post, :patch, :delete]
      match :show_advance_paid, via: [:get, :put, :post, :patch, :delete]
      match :show_advance_paid_entry, via: [:get, :put, :post, :patch, :delete]
      match :refresh_pg_payment, via: [:get]
      match :mark_paid, via: [:get, :put, :post, :patch, :delete]
      match :mark_as_paid, via: [:get, :put, :post, :patch, :delete]
      match :edit_advance_paid_entry, via: [:get, :put, :post, :patch, :delete]
      match :update_advance_paid_entry, via: [:get, :put, :post, :patch, :delete]
      match :advance_paid_entry_form, via: [:get, :put, :post, :patch, :delete]
      match :get_details_of_transport_orders, via: [:get, :put, :post, :patch, :delete]
      match :get_valid_uoms_for_charge_type, via: [:get, :put, :post, :patch, :delete]
      match :get_payment_mode_info, via: [:get, :put, :post, :patch, :delete]
      match :get_appropriate_vendor_list, via: [:get]
      match :show_rule_on_charge, via: [:get]
      match :additional_charge, via: [:get, :put, :post, :patch, :delete]
      match :add_new_charge, via: [:get, :put, :post, :patch, :delete]
    end

    member do
      match :edit_tan_no, via: [:get, :put, :post, :patch, :delete]
      match :update_tan_no, via: [:get, :put, :post, :patch, :delete]
    end
  end

  resources :invoices do
    member do
      match :export, via: [:get, :put, :post, :patch, :delete]
      match :request_export_file, via: [:get, :put, :post, :patch, :delete]
      match :export_file, via: [:get, :put, :post, :patch, :delete]
      match :print, via: [:get, :put, :post, :patch, :delete]
      match :prepare, via: [:get, :put, :post, :patch, :delete]
      match :approve, via: [:get, :put, :post, :patch, :delete]
      match :reject_form, via: [:get, :put, :post, :patch, :delete]
      match :reject, via: [:get, :put, :post, :patch, :delete]
      match :edit_invoice_charge, via: [:get, :put, :post, :patch, :delete]
      match :update_invoice_charge, via: [:get, :put, :post, :patch, :delete]
      match :new_invoice_charge, via: [:get, :put, :post, :patch, :delete]
      match :create_invoice_charge, via: [:get, :put, :post, :patch, :delete]
      match :close, via: [:get, :put, :post, :patch, :delete]
      match :cancel, via: [:get, :put, :post, :patch, :delete]
      match :cancel_form, via: [:get, :put, :post, :delete]
      match :move_consignments, via: [:get, :put, :post, :patch, :delete]
      match :revise, via: [:get, :put, :post, :patch, :delete]
      match :recompute_tax, via: [:get, :put, :post, :patch, :delete]
      match :request_pods_zip, via: [:get, :put, :post, :patch, :delete]
      match :email, via: [:get, :put, :post, :patch, :delete]
      match :email_form, via: [:get, :put, :post, :patch, :delete]
      match :submit, via: [:get, :put, :post, :patch, :delete]
      match :post_e_invoice, via: [:get, :put, :post, :patch, :delete]
      match :cancel_e_invoice, via: [:get, :put, :post, :patch, :delete]
      match :unpublish_to_customer, via: [:get, :put, :post, :patch, :delete]
      match :unpublish_to_vendor, via: [:get, :put, :post, :patch, :delete]
      match :add_consignments, via: [:get, :put, :post, :patch, :delete]
      match :add_tos_credit_or_debit_note, via: [:get, :put, :post, :patch, :delete]
      match :create_bill_credit_or_debit_note, via: [:get, :put, :post, :patch, :delete]
      match :create_bill_against_invoice, via: [:get, :put, :post, :patch, :delete]
      match :update_charges_sso_credit_or_debit_note, via: [:get, :put, :post, :patch, :delete]
      match :delete_to_from_credit_or_debit_note, via: [:get, :put, :post, :patch, :delete]
      match :add_service_orders, via: [:get, :put, :post, :patch, :delete]
      match :inspect_to_add_invoice, via: [:get, :put, :post, :patch, :delete]
      match :inspect_to_add_so_to_invoice, via: [:get, :put, :post, :patch, :delete]
      match :inspect_to_add_tos_credit_or_debit_note, via: [:get, :put, :post, :patch, :delete]
      match :edit_invoice_service, via: [:get, :put, :post, :patch, :delete]
      match :generate_invoice_reference, via: [:get, :put, :post, :patch, :delete]
      match :generate_vendor_invoice_reference, via: [:get, :put, :post, :patch, :delete]
      get :edit_invoice_print_layout
      get :show_pending_revisions
      get :show_pods
      get :mark_as_short_term_credit_form
      put :mark_as_short_term_credit
      get :sign
      get :get_all_events
      get :get_invoice_print_layout
    end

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
end

  
resources :reconciliations do
  member do
    match :check_for_close, via: [:get, :put, :post, :patch, :delete]
    match :close, via: [:get, :put, :post, :patch, :delete]
    match :recompute, via: [:get, :put, :post, :patch, :delete]
  end
end

resources :reconcile_details do
  member do
    match :edit_reconcilable, via: [:get, :put, :post, :patch, :delete]
    match :update_reconcilable, via: [:get, :put, :post, :patch, :delete]
    match :reconciliation_charge_details, via: [:get, :put, :post, :patch, :delete]
  end
  collection do
    get :bulk_resolve_form
    put :bulk_resolve_update
    get :refreshed_reconcile_details
    put :reprocess_errored_reconcile_details
  end
end

resources :reprocessable_api_requests, only: [:index, :show]

resources :gates do
  # No additional routes defined
end

resources :async_requests, only: [] do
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

resources :procurements, only: [:index, :edit, :update] do
  collection do
    match :reprocure, via: [:get, :put, :post, :patch, :delete]
  end
  resources :challans, except: [:destroy, :edit, :update, :index] do
    member do
      match :list_lrs, via: [:get, :put, :post, :patch, :delete]
      match :create_lr, via: [:get, :put, :post, :patch, :delete]
      match :create_trip_lr, via: [:get, :put, :post, :patch, :delete]
      match :add_lr_form, via: [:get, :put, :post, :patch, :delete]
      match :add_lr, via: [:get, :put, :post, :patch, :delete]
      match :print, via: [:get, :put, :post, :patch, :delete]
      match :trip_details, via: [:get, :put, :post, :patch, :delete]
      match :edit_gps_id, via: [:get, :put, :post, :patch, :delete]
      match :update_gps_id, via: [:get, :put, :post, :patch, :delete]
      match :schedule, via: [:get, :put, :post, :patch, :delete]
      match :fetch_attached_vehicles, via: [:get, :put, :post, :patch, :delete]
      match :attach_to_attached_vehicle, via: [:get, :put, :post, :patch, :delete]
      match :edit_ba, via: [:get, :put, :post, :patch, :delete]
      match :update_ba, via: [:get, :put, :post, :patch, :delete]
      match :edit_vehicle, via: [:get, :put, :post, :patch, :delete]
      match :update_vehicle, via: [:get, :put, :post, :patch, :delete]
      match :check_consent, via: [:get, :put, :post, :patch, :delete]
      match :edit_payment_mode, via: [:get, :put, :post, :patch, :delete]
      match :update_payment_mode, via: [:get, :put, :post, :patch, :delete]
      match :edit_pan_number, via: [:get, :put, :post, :patch, :delete]
      match :update_pan_number, via: [:get, :put, :post, :patch, :delete]
    end
    resources :phone_geolocations, except: [:index, :show, :edit, :update, :new, :create, :destroy] do
      collection do
        match :show_phone, via: [:get, :put, :post, :patch, :delete]
      end
    end
  end
end

resources :challans, only: [] do
  member do
    match :modify_avo, via: [:get, :put, :post, :patch, :delete]
    match :update_avo, via: [:get, :put, :post, :patch, :delete]
    match :search_avo, via: [:get, :put, :post, :patch, :delete]
    match :email_form, via: [:get, :put, :post, :patch, :delete]
    match :email, via: [:get, :put, :post, :patch, :delete]
  end
end

resources :vehicle_orders do
  member do
    get :show_vo_dispatch_form
  end
end

match 'new_challan_now', to: 'challans#new_challan_now', as: :new_challan_now, via: [:get, :put, :post, :patch, :delete]
match 'create_challan_now', to: 'challans#create_challan_now', as: :create_challan_now, via: [:get, :put, :post, :patch, :delete]
match 'fetch_ba_truck_category_list', to: 'challans#fetch_ba_truck_category_list', as: :fetch_ba_truck_category_list, via: [:get, :put, :post, :patch, :delete]
match 'service_provider_is_broker', to: 'challans#service_provider_is_broker', as: :service_provider_is_broker, via: [:get]
match 'validate_truck_category', to: 'challans#validate_truck_category', as: :validate_truck_category, via: [:get, :post]
match 'gst_percentage', to: 'invoices#gst_percentage', as: :gst_percentage, via: [:get, :post]
match 'change_billing_level_form', to: 'charges#change_billing_level_form', as: :change_billing_level_form, via: [:get, :post]
match 'change_billing_level', to: 'charges#change_billing_level', as: :change_billing_level, via: [:get, :post, :put]
match 'dispatch_form', to: 'challans#dispatch_form', as: :dispatch_form, via: [:get]
match 'dispatch_update', to: 'challans#dispatch_update', as: :dispatch_update, via: [:post]
match 'record_pickup_form', to: 'challans#record_pickup_form', as: :record_pickup_form, via: [:get]
match 'record_pickup_update', to: 'challans#record_pickup_update', as: :record_pickup_update, via: [:put, :post]
match 'edit_invoice', to: 'challans#edit_invoice', as: :edit_invoice_challan, via: [:get]
match 'update_invoice', to: 'challans#update_invoice', as: :update_invoice, via: [:put, :post]

resources :shipper_procurements do
  member do
    get :consignments
  end
end

resources :weights do
  collection do
    match :update_facilities, via: [:get, :put, :post, :patch, :delete]
    match :update_weight, via: [:get, :put, :post, :patch, :delete]
    match :update_transport_orders, via: [:get, :put, :post, :patch, :delete]
    get :record
  end
end

resources :notification_subscriptions, only: [] do
  collection do
    get :multi_edit
    post :multi_update
    post :add_new_charge
  end
end

resources :vehicle_availabilities do
  collection do
    match :search, via: [:get, :put, :post, :patch, :delete]
    get :new_check_in_form
  end
  member do
    match :update_status, via: [:get, :put, :post, :patch, :delete]
    match :checkin_form, via: [:get, :put, :post, :patch, :delete]
    match :gate_pass_print, via: [:get, :put, :post, :patch, :delete]
    match :cancel_vehicle, via: [:get, :put, :post, :patch, :delete]
  end
end

resources :vehicles do
  collection do
    get :search
  end
  member do
    get :blacklist
    put :blacklist
    get :get_all_events
    get :details
  end
end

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
  get '/vehicle_orders', to: 'attached_vehicles#vehicle_orders'
end

resources :attached_vehicle_replacements
resources :attached_vehicle_orders do
  member do
    get :carried_transport_orders
  end
end

resources :inventories, only: [:index] do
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

resources :vehicle_requests, only: [:new, :create]
resources :reusable_packages
resources :activity_slas do
  collection do
    get :next_activities_list
  end
end

match '*all', to: 'integration/integrations#cors_preflight_check', constraints: { method: 'OPTIONS' }, via: [:get, :put, :post, :patch, :delete]

namespace :integration do
  resources :pickup_requests, only: [] do
    post :create, on: :collection
  end
  resources :requests, only: [] do
    collection do
      match :received, via: [:get, :put, :post, :patch, :delete]
      match :initiated, via: [:get, :put, :post, :patch, :delete]
    end
    member do
      get :detail
      post :cancel
    end
  end
  resources :facilities, only: [] do
    collection do
      post :create
      post :manage
    end
    member do
      post :update
    end
  end
  resources :companies, only: [] do
    collection do
      post :manage
      post :create
    end
  end
  resources :products, only: [] do
    member do
      get :detail
      post :delete
    end
  end
  resources :users, only: [] do
    collection do
      match :get_label_print_template, via: [:get, :post]
      match :user_privileges, via: [:get, :post]
    end
    member do
      match :docket_numbers, via: [:get, :post]
      match :getODANSLRegionPincodes, via: [:get]
    end
  end
  resources :consignments, only: [:show] do
    collection do
      match :track, via: [:get, :put, :post, :patch, :delete]
      match :list, via: [:get, :put, :post, :patch, :delete]
      post :assign_invoice
      post :hold
      post :release
      post :record_payment
      post :create_packages
      post :fetch_package_label
      post :fetch_packages_for_lr
      post :scan_and_deliver_lr
    end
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

  resources :challans, only: [:show] do
    match :list, via: [:get, :put, :post, :patch, :delete]
  end

  resources :vehicles, only: [] do
    get :plan, on: :collection
  end

  resources :shipx_customers, only: [] do
    match :list, via: [:get, :put, :post, :patch, :delete]
  end

  resources :invoices, only: [] do
    collection do
      match :list, via: [:get, :put, :post, :patch, :delete]
      post :close
    end
    member do
      post :published
      get :detail
      get :detail_bc
    end
  end
end

resources :payments, only: [] do
  collection do
    match :list, via: [:get, :put, :post, :patch, :delete]
    post :mark
    post :record
    post :payment_modes
    post :mark_as_completed
  end
  member do
    post :callback
    get :payment_status
  end
end

resource :supplementary_service_orders, only: [:create] do
  collection do
    post :list
  end
end

resources :codes, only: [] do
  collection do
    match :list, via: [:get, :put, :post, :patch, :delete]
  end
end

get 'trips/:id/consignments/:lr_id/detail', to: 'trips#consignment_details', as: :consignment_details

resources :trips, only: [] do
  collection do
    match :find, via: [:get, :put, :post, :patch, :delete]
  end
  member do
    match :detail, via: [:get, :put, :post, :patch, :delete]
    match :detail2, via: [:get, :put, :post, :patch, :delete]
    post :confirm
    post :close
    post :dispatch_trip
    get :metadata
    get :secondary_customer_facilities_for_shippers
    post :create_lr
  end
  resources :consignments, only: [] do
    member do
      post :pickup
      post :pickup_attempt
    end
  end
end

resources :rates, only: [] do
  collection do
    match :find, via: [:get, :put, :post, :patch, :delete]
    put :revise_rate
  end
end

resources :geolocations, only: [] do
  collection do
    match :track, via: [:get, :put, :post, :patch, :delete]
  end
end

resources :rfp_headers, only: [:create, :update] do
  resources :rfp_lanes, only: [:create], path: 'lanes'
  resources :rfp_responses, only: [:update, :index], path: 'responses'
end

resources :internal_orders, only: [] do
  collection do
    post :manage
<<<<<<< HEAD
  end
end

resources :check_list_headers, only: [] do
  collection do
    match :find, via: [:get, :put, :post, :patch, :delete]
    match :update_response, via: [:get, :put, :post, :patch, :delete]
  end
end
=======
  end
end

resources :check_list_headers, only: [] do
  collection do
    match :find, via: [:get, :put, :post, :patch, :delete]
    match :update_response, via: [:get, :put, :post, :patch, :delete]
  end
end
>>>>>>> 7c4ac85... modified the whole route file because it uses match keyword, and match keyword is not usable in rails 5 , so changed it according to rails 5

namespace :uiapi do
  resources :locations
  resources :charges, only: [] do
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
  resources :attachments, only: [:create, :destroy] do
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
  resources :supplementary_services, only: [:show, :update] do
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
      get :get_provided_for_detail
      get :get_vendor_supplementary_service_order_bill
      get :get_customer_supplementary_service_order_bill
      get :get_attachments
      get :get_facility
      get :edit_hold_status
      post :update_hold_status
      get :get_recoverable_list
    end
  end
  resources :zonget_customer_supplementary_service_order_billes, only: [:index, :create]
  resources :location_size_codes, only: [:index]
  resources :users, only: [] do
    collection do
      match :profile, via: [:get, :put, :post, :patch, :delete]
    end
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
      get :pods_zip_async_requests_index
      post :pods_zip_request
      get :get_shippers_or_service_providers
    end
    member do
      get :pods_zip_async_request_show
    end
  end
end

resources :privilege_subscriptions, only: [] do
  collection do
    get :multi_edit
    put :multi_edit
    post :multi_edit
    patch :multi_edit
    delete :multi_edit

    get :multi_update
    put :multi_update
    post :multi_update
    patch :multi_update
    delete :multi_update

    get :update_subscription_table
    put :update_subscription_table
    post :update_subscription_table
    patch :update_subscription_table
    delete :update_subscription_table

    get :new_privilege_group
    put :new_privilege_group
    post :new_privilege_group
    patch :new_privilege_group
    delete :new_privilege_group

    get :create_privilege_group
    put :create_privilege_group
    post :create_privilege_group
    patch :create_privilege_group
    delete :create_privilege_group

    get :delete_privilege_group
    put :delete_privilege_group
    post :delete_privilege_group
    patch :delete_privilege_group
    delete :delete_privilege_group

    get :get_privilege_group_audits
    put :get_privilege_group_audits
    post :get_privilege_group_audits
    patch :get_privilege_group_audits
    delete :get_privilege_group_audits
  end
end

  
resources :lanes, only: [] do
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

resources :lanes2, only: [] do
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
  # Non-resourceful routes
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
    resources :supervisors, only: [] do
      collection do
        get :reassign
      end
    end
    resources :account_managers, only: [] do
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
    resources :task_types, only: [] do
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

  resources :rosterings, only: [:index] do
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

  resources :documents, only: [:index, :show] # Adjust as needed
end


  # resources :drivers do
  #   collection do
  #   end
  # end
  
# Routes for Drivers
resources :drivers do
  collection do
    match :ajax_create, via: [:get, :put, :post, :patch, :delete]
    get :ajax_new
    get :search
  end
  member do
    get :generate_otp
  end
end

# Routes for Subscribed Drivers
resources :subscribed_drivers do
  collection do
    match :ajax_create, via: [:get, :put, :post, :patch, :delete]
    get :search
  end
end

# Routes for Dock Records
resources :dock_records do
  member do
    post :record_dock
  end
  collection do
    get :vehicle_list_for_dock_in
    get :cancel_dock_assignment
  end
end

# Resourceful Routes for Calendars
resources :calendars

# Custom Routes for Hold Type Subscriptions
scope '/hold_type_subscriptions' do
  get '/settings', to: 'hold_type_subscriptions#settings', as: :settings_hold_type_subscriptions
  get '/show_hold_type_subscriptions_list', to: 'hold_type_subscriptions#show_hold_type_subscriptions_list', as: :show_hold_type_subscriptions_list
  get '/show_default_hold_subscriptions_list', to: 'hold_type_subscriptions#show_default_hold_subscriptions_list', as: :show_default_hold_subscriptions_list
  post '/create_hold_task_type', to: 'hold_type_subscriptions#create_hold_task_type'
  post '/create_default_hold_type', to: 'hold_type_subscriptions#create_default_hold_type'
  post '/update_hold_task_type', to: 'hold_type_subscriptions#update_hold_task_type'
  get '/edit_hold_status', to: 'hold_type_subscriptions#edit_hold_status', as: :edit_hold_status_common
  get '/request_revision', to: 'hold_type_subscriptions#request_revision', as: :request_revision
  post '/update_hold_status', to: 'hold_type_subscriptions#update_hold_status', as: :update_hold_status_common
  post '/update_revision_request', to: 'hold_type_subscriptions#update_revision_request', as: :update_revision_request
  match '/create_hold_task_type_mapping', to: 'hold_type_subscriptions#create_hold_task_type_mapping', as: :create_hold_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  match '/create_default_hold_type_mapping', to: 'hold_type_subscriptions#create_default_hold_type_mapping', as: :create_default_hold_type_mapping, via: [:get, :put, :post, :patch, :delete]
  delete '/destroy_hold_type_subscriptions/:id', to: 'hold_type_subscriptions#destroy_hold_type_subscriptions', as: :destroy_hold_type_subscriptions
  delete '/destroy_default_hold_type/:id', to: 'hold_type_subscriptions#destroy_default_hold_type', as: :destroy_default_hold_type
end

# Custom Routes for Task Dashboards
scope '/task_dashboards' do
  get '/', to: 'task_dashboards#index', as: :task_dashboards
  get '/inbox', to: 'task_dashboards#inbox', as: :inbox_task_dashboards
  get '/assigned_tasks', to: 'task_dashboards#assigned_tasks', as: :assigned_tasks_task_dashboards
  get '/outbox', to: 'task_dashboards#outbox', as: :outbox_task_dashboards
  get '/inbox_search', to: 'task_dashboards#inbox_search', as: :inbox_search_task_dashboards
  get '/assigned_tasks_search', to: 'task_dashboards#assigned_tasks_search', as: :assigned_tasks_search_task_dashboards
  get '/outbox_search', to: 'task_dashboards#outbox_search', as: :outbox_search_task_dashboards
  match '/update_task_status/:id', to: 'task_dashboards#update_task_status', as: :remote_task_update, via: [:get, :put, :post, :patch, :delete]
  match '/re_create_approval_task/:id', to: 'task_dashboards#re_create_approval_task', as: :re_create_approval_task, via: [:get, :put, :post, :patch, :delete]
  match '/cancel_or_reject_task_status/:id', to: 'task_dashboards#cancel_or_reject_task_status', as: :cancel_or_reject_task_status, via: [:get, :put, :post, :patch, :delete]
  match '/edit_note/:id', to: 'task_dashboards#edit_note', as: :edit_note, via: [:get, :put, :post, :patch, :delete]
  match '/assign_tasks/:id', to: 'task_dashboards#assign_tasks', as: :assign_tasks, via: [:get, :put, :post, :patch, :delete]
  match '/approval_users/:id', to: 'task_dashboards#approval_users', as: :approval_users, via: [:get, :put, :post, :patch, :delete]
  match '/assign_task_status/:id', to: 'task_dashboards#assign_task_status', as: :assign_task_status, via: [:get, :put, :post, :patch, :delete]
  match '/show_task_detail/:id', to: 'task_dashboards#show_task_detail', as: :show_task_detail, via: [:get, :put, :post, :patch, :delete]
  match '/create_execute_task', to: 'task_dashboards#create_execute_task', as: :create_execute_task, via: [:get, :put, :post, :patch, :delete]
  match '/update_execute_task', to: 'task_dashboards#update_execute_task', as: :update_execute_task, via: [:get, :put, :post, :patch, :delete]
  match '/fetch_users_for_execute_task', to: 'task_dashboards#fetch_users_for_execute_task', as: :fetch_users_for_execute_task, via: [:get]
  get '/tasks_summary', to: 'task_dashboards#tasks_summary', as: :tasks_summary_task_dashboards
  get '/bulk_approval_or_reject_form', to: 'task_dashboards#bulk_approval_or_reject_form', as: :bulk_approval_or_reject_form_task_dashboards
end

# Custom Routes for Revision Request Headers
scope '/revision_request_headers' do
  get '/view_weight_revision', to: 'revision_request_headers#view_weight_revision', as: :view_weight_revision
  get '/view_charge_revision', to: 'revision_request_headers#view_charge_revision', as: :view_charge_revision
  get '/show_revision_type_subscriptions_list', to: 'revision_request_headers#show_revision_type_subscriptions_list', as: :show_revision_type_subscriptions_list
  match '/create_revision_task_type_mapping', to: 'revision_request_headers#create_revision_task_type_mapping', as: :create_revision_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  post '/create_revision_task_type', to: 'revision_request_headers#create_revision_task_type', as: :create_revision_task_type
  post '/update_weight_revision', to: 'revision_request_headers#update_weight_revision', as: :update_weight_revision
  delete '/destroy_revision_type_subscriptions/:id', to: 'revision_request_headers#destroy_revision_type_subscriptions', as: :destroy_revision_type_subscriptions
end

# Custom Routes for Analytics
scope '/analytics' do
  match '/redirect', to: 'analytics#redirect', as: :analytics_redirect, via: [:get, :put, :post, :patch, :delete]
  match '/view', to: 'analytics#show_view', as: :analytics_show_view, via: [:get, :put, :post, :patch, :delete]
end

# Catch-All Route
match '/:controller(/:action(/:id))', via: [:get, :put, :post, :patch, :delete]

# Routes for Vehicle Check Type Subscriptions
scope '/vehicle_check_type_subscriptions' do
  get '/show_vehicle_check_type_subscriptions_list', to: 'vehicle_check_type_subscriptions#show_vehicle_check_type_subscriptions_list', as: :show_vehicle_check_type_subscriptions_list
  match '/create_vehicle_check_task_type_mapping', to: 'vehicle_check_type_subscriptions#create_vehicle_check_task_type_mapping', as: :create_vehicle_check_task_type_mapping, via: [:get, :put, :post, :patch, :delete]
  match '/create_vehicle_check_task_type', to: 'vehicle_check_type_subscriptions#create_vehicle_check_task_type', as: :create_vehicle_check_task_type, via: [:get, :put, :post, :patch, :delete]
  delete '/destroy_vehicle_check_type_subscriptions', to: 'vehicle_check_type_subscriptions#destroy_vehicle_check_type_subscriptions', as: :destroy_vehicle_check_type_subscriptions
end

# Routes for Support Utils
resources :support_utils, only: [:new, :index] do
  collection do
    post :import
    get :download_file
<<<<<<< HEAD
  end
end
  
=======
  end
end
  

resources :reports do
  collection do
    get :new_metabase_schedule
    put :create_metabase_schedule
    match :fetch_customer_emails, via: [:get, :put, :post, :patch, :delete]
  end
end

>>>>>>> 7c4ac85... modified the whole route file because it uses match keyword, and match keyword is not usable in rails 5 , so changed it according to rails 5

resources :reports do
  collection do
    get :new_metabase_schedule
    put :create_metabase_schedule
    match :fetch_customer_emails, via: [:get, :put, :post, :patch, :delete]
  end
end


end