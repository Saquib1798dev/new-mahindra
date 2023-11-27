# encoding: UTF-8
# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# Note that this schema.rb definition is the authoritative source for your
# database schema. If you need to create the application database on another
# system, you should be using db:schema:load, not running all the migrations
# from scratch. The latter is a flawed and unsustainable approach (the more migrations
# you'll amass, the slower it'll run and the greater likelihood for issues).
#
# It's strongly recommended to check this file into your version control system.

ActiveRecord::Schema.define(:version => 20230331063011) do

  create_table "activity_slas", :force => true do |t|
    t.integer  "company_id"
    t.integer  "facility_id"
    t.string   "activity"
    t.string   "cut_off_time"
    t.string   "next_activity1"
    t.integer  "next_activity1_target_days"
    t.string   "next_activity1_target_time"
    t.string   "next_activity2"
    t.integer  "next_activity2_target_days"
    t.string   "next_activity2_target_time"
    t.string   "next_activity3"
    t.integer  "next_activity3_target_days"
    t.string   "next_activity3_target_time"
    t.datetime "created_at",                 :null => false
    t.datetime "updated_at",                 :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "acts_as_xapian_jobs", :force => true do |t|
    t.string  "model",    :null => false
    t.integer "model_id", :null => false
    t.string  "action",   :null => false
  end

  add_index "acts_as_xapian_jobs", ["model", "model_id"], :name => "index_acts_as_xapian_jobs_on_model_and_model_id"

  create_table "additional_ref_configs", :force => true do |t|
    t.string   "name",                      :limit => 50
    t.string   "entity",                    :limit => 50
    t.text     "additional_attributes"
    t.integer  "company_id"
    t.integer  "shipx_customer_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                              :null => false
    t.datetime "updated_at",                              :null => false
    t.integer  "ui_group_category_code_id"
  end

  add_index "additional_ref_configs", ["company_id", "entity"], :name => "index_additional_ref_configs_on_company_id_and_entity"
  add_index "additional_ref_configs", ["shipx_customer_id"], :name => "index_additional_ref_configs_on_shipx_customer_id"

  create_table "additional_refs", :force => true do |t|
    t.integer  "additional_referenceable_id"
    t.string   "additional_referenceable_type"
    t.text     "data",                          :limit => 16777215
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                        :null => false
    t.datetime "updated_at",                                        :null => false
  end

  add_index "additional_refs", ["additional_referenceable_type", "additional_referenceable_id"], :name => "idx_referenceable_id_type"

  create_table "airports_regions", :id => false, :force => true do |t|
    t.integer "region_id"
    t.integer "airport_id"
  end

  create_table "allowable_excursions", :force => true do |t|
    t.integer  "shipper_id"
    t.string   "code",            :limit => 64
    t.string   "description",     :limit => 256
    t.float    "min_temperature"
    t.float    "max_temperature"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                     :null => false
    t.datetime "updated_at",                     :null => false
  end

  create_table "analytics_jobs", :force => true do |t|
    t.integer  "entity_id",                                       :null => false
    t.string   "entity_type",                                     :null => false
    t.integer  "shipx_cust_id",                                   :null => false
    t.string   "status",           :limit => 1,  :default => "o", :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                      :null => false
    t.datetime "updated_at",                                      :null => false
    t.string   "true_entity_type", :limit => 50
    t.string   "batch_id",         :limit => 40
  end

  add_index "analytics_jobs", ["batch_id"], :name => "index_analytics_jobs_on_batch_id"
  add_index "analytics_jobs", ["entity_type", "entity_id"], :name => "idx_analytics_jobs_on_entity"
  add_index "analytics_jobs", ["shipx_cust_id", "true_entity_type", "status", "entity_id"], :name => "idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id"

  create_table "api_metadata", :force => true do |t|
    t.integer  "user_id"
    t.string   "guid"
    t.integer  "shipx_customer_id"
    t.string   "request_tag"
    t.string   "user_agent"
    t.string   "login_type"
    t.text     "api_input"
    t.integer  "response_http_code"
    t.string   "api_error_code"
    t.string   "api_error_message"
    t.string   "client_ip"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.string   "controller",         :limit => 100
    t.string   "action",             :limit => 50
    t.string   "format",             :limit => 100
    t.string   "uri",                :limit => 4000
    t.string   "ref1",               :limit => 4000
    t.string   "ref2",               :limit => 4000
    t.string   "ref3",               :limit => 4000
  end

  create_table "api_metadata_summaries", :force => true do |t|
    t.integer  "shipx_customer_id"
    t.date     "date"
    t.string   "controller"
    t.string   "action"
    t.integer  "response_http_code"
    t.integer  "count"
    t.decimal  "avg_response_time",  :precision => 12, :scale => 5
    t.datetime "created_at",                                        :null => false
    t.datetime "updated_at",                                        :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "appointment_slots", :force => true do |t|
    t.integer  "company_id"
    t.string   "name"
    t.string   "slot_from",  :limit => 5, :default => "09:00"
    t.string   "slot_to",    :limit => 5, :default => "18:00"
    t.float    "cut_off"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "async_requests", :force => true do |t|
    t.text     "criteria"
    t.string   "request"
    t.string   "status"
    t.integer  "creator_company_id"
    t.datetime "created_at",         :null => false
    t.datetime "updated_at",         :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.string   "remarks"
  end

  create_table "attached_vehicle_replacements", :force => true do |t|
    t.integer  "attached_vehicle_id"
    t.integer  "vehicle_id"
    t.integer  "driver_id"
    t.string   "status",              :limit => 50
    t.string   "view_type",           :limit => 50
    t.datetime "start_date"
    t.datetime "end_date"
    t.boolean  "is_temporary",                      :default => true
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                          :null => false
    t.datetime "updated_at",                                          :null => false
  end

  create_table "attached_vehicles", :force => true do |t|
    t.integer  "service_provider_id"
    t.integer  "service_receiver_id"
    t.integer  "vehicle_id"
    t.integer  "contract_id"
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.integer  "facility_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "driver_id"
    t.decimal  "target_distance",      :precision => 12, :scale => 3
    t.string   "target_distance_uom"
    t.string   "name"
    t.integer  "attached_vehicle_id"
    t.integer  "truck_category_id"
    t.string   "trip_type"
    t.boolean  "is_pickup_vehicle",                                   :default => true
    t.boolean  "is_feeder_vehicle",                                   :default => true
    t.boolean  "is_line_haul_vehicle",                                :default => true
    t.boolean  "is_delivery_vehicle",                                 :default => true
  end

  add_index "attached_vehicles", ["vehicle_id"], :name => "index_attached_vehicles_on_vehicle_id"

  create_table "attachment_inprogresses", :force => true do |t|
    t.string   "barcode"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at", :null => false
    t.datetime "updated_at", :null => false
  end

  create_table "attachments", :force => true do |t|
    t.string   "document_file_name"
    t.string   "document_content_type"
    t.integer  "document_file_size"
    t.datetime "document_updated_at"
    t.string   "document_type"
    t.integer  "attachable_id"
    t.string   "attachable_type"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_verified",            :default => false
    t.string   "verified_by"
    t.string   "paperclip_tag"
    t.integer  "shipx_customer_id"
    t.boolean  "verification_attempted", :default => false
  end

  add_index "attachments", ["attachable_type", "attachable_id"], :name => "index_attachments_on_attachable_type_and_attachable_id"

  create_table "audits", :force => true do |t|
    t.integer  "auditable_id"
    t.string   "auditable_type"
    t.integer  "user_id"
    t.string   "user_type"
    t.string   "username"
    t.string   "action"
    t.text     "audited_changes"
    t.string   "comment"
    t.integer  "version",         :default => 0
    t.datetime "created_at"
    t.string   "remote_address"
    t.integer  "associated_id"
    t.string   "associated_type"
  end

  add_index "audits", ["associated_id", "associated_type"], :name => "associated_index"
  add_index "audits", ["auditable_id", "auditable_type"], :name => "auditable_index"
  add_index "audits", ["created_at"], :name => "index_audits_on_created_at"
  add_index "audits", ["user_id", "user_type"], :name => "user_index"

  create_table "barcoded_items", :force => true do |t|
    t.integer  "transport_order_id"
    t.string   "barcode",            :limit => 50
    t.string   "string",             :limit => 50
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "received"
  end

  add_index "barcoded_items", ["transport_order_id"], :name => "index_barcoded_items_on_transport_order_id"

  create_table "batch_headers", :force => true do |t|
    t.string   "type",                :limit => 60
    t.string   "batch_id",            :limit => 60
    t.integer  "provision_header_id"
    t.string   "status",              :limit => 60
    t.datetime "submitted_at"
    t.datetime "completed_at"
    t.datetime "created_at",                        :null => false
    t.datetime "updated_at",                        :null => false
    t.string   "doc_number",          :limit => 60
    t.string   "ref1"
    t.string   "ref2"
    t.string   "ref3"
  end

  add_index "batch_headers", ["batch_id"], :name => "index_batch_headers_on_batch_id"
  add_index "batch_headers", ["type", "provision_header_id"], :name => "index_batch_headers_on_type_and_provision_header_id"

  create_table "calendar_exceptions", :force => true do |t|
    t.string   "exception_type", :limit => 10
    t.string   "effective_on"
    t.string   "reason"
    t.integer  "calendar_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "calendar_exceptions", ["calendar_id", "exception_type", "effective_on"], :name => "calendar_exceptions_idx1"

  create_table "calendars", :force => true do |t|
    t.boolean  "monday_is_working",                 :default => true
    t.string   "monday_opens_at",      :limit => 5, :default => "09:00"
    t.string   "monday_closes_at",     :limit => 5, :default => "18:00"
    t.boolean  "tuesday_is_working",                :default => true
    t.string   "tuesday_opens_at",     :limit => 5, :default => "09:00"
    t.string   "tuesday_closes_at",    :limit => 5, :default => "18:00"
    t.boolean  "wednesday_is_working",              :default => true
    t.string   "wednesday_opens_at",   :limit => 5, :default => "09:00"
    t.string   "wednesday_closes_at",  :limit => 5, :default => "18:00"
    t.boolean  "thursday_is_working",               :default => true
    t.string   "thursday_opens_at",    :limit => 5, :default => "09:00"
    t.string   "thursday_closes_at",   :limit => 5, :default => "18:00"
    t.boolean  "friday_is_working",                 :default => true
    t.string   "friday_opens_at",      :limit => 5, :default => "09:00"
    t.string   "friday_closes_at",     :limit => 5, :default => "18:00"
    t.boolean  "saturday_is_working",               :default => false
    t.string   "saturday_opens_at",    :limit => 5, :default => ""
    t.string   "saturday_closes_at",   :limit => 5, :default => ""
    t.boolean  "sunday_is_working",                 :default => false
    t.string   "sunday_opens_at",      :limit => 5, :default => ""
    t.string   "sunday_closes_at",     :limit => 5, :default => ""
    t.integer  "calendarable_id"
    t.string   "calendarable_type"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "name"
    t.integer  "company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  add_index "calendars", ["calendarable_id", "calendarable_type"], :name => "calendars_idx1"

  create_table "category_code_company_refs", :force => true do |t|
    t.integer  "category_code_id"
    t.integer  "company_id"
    t.text     "data",             :limit => 16777215
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                           :null => false
    t.datetime "updated_at",                           :null => false
  end

  add_index "category_code_company_refs", ["company_id", "category_code_id"], :name => "idx_company_category_code_id"

  create_table "category_code_types", :force => true do |t|
    t.string   "category",                  :limit => 50
    t.string   "reference_1_desc",          :limit => 50
    t.string   "reference_2_desc",          :limit => 50
    t.string   "reference_3_desc",          :limit => 50
    t.string   "reference_4_desc",          :limit => 50
    t.string   "reference_5_desc",          :limit => 50
    t.boolean  "managed_by_shipx_customer"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                              :null => false
    t.datetime "updated_at",                              :null => false
    t.string   "reference_1_type"
    t.string   "reference_2_type"
    t.string   "reference_3_type"
    t.string   "reference_4_type"
    t.string   "reference_5_type"
    t.string   "reference_6_type"
    t.string   "reference_7_type"
    t.string   "reference_6_desc",          :limit => 50
    t.string   "reference_7_desc",          :limit => 50
  end

  add_index "category_code_types", ["category"], :name => "index_category_code_types_on_category"

  create_table "category_codes", :force => true do |t|
    t.string  "name",        :limit => 50
    t.integer "creator_id"
    t.integer "updater_id"
    t.string  "category",    :limit => 40
    t.integer "company_id"
    t.string  "description"
    t.string  "reference_1"
    t.string  "reference_2"
    t.string  "reference_3"
    t.string  "reference_4"
    t.string  "reference_5"
    t.string  "reference_6"
    t.string  "reference_7"
  end

  add_index "category_codes", ["category", "company_id", "name"], :name => "index_category_codes_on_category_and_company_id_and_name"
  add_index "category_codes", ["category"], :name => "index_category_codes_on_category"

  create_table "charge_line_items", :force => true do |t|
    t.string   "description"
    t.decimal  "applicable_tax_rate",               :precision => 12, :scale => 3
    t.decimal  "units",                             :precision => 12, :scale => 3
    t.decimal  "total_charge",                      :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "chargeable_id"
    t.decimal  "unit_charge",                       :precision => 12, :scale => 3
    t.string   "currency",            :limit => 20,                                :default => "INR"
    t.string   "unit_measure",        :limit => 10
    t.decimal  "estimated_units",                   :precision => 12, :scale => 3
    t.string   "chargeable_type",     :limit => 40
    t.integer  "sequence_number"
    t.boolean  "is_minimum_charge",                                                :default => false
    t.integer  "rating_rule_id"
    t.string   "notes"
    t.boolean  "is_tax_line",                                                      :default => false
    t.decimal  "fixed_charge",                      :precision => 12, :scale => 3
  end

  add_index "charge_line_items", ["chargeable_id", "description"], :name => "by_service_provider_response_and_description"
  add_index "charge_line_items", ["chargeable_id"], :name => "index_response_line_items_on_response_id"

  create_table "check_list_header_details", :force => true do |t|
    t.integer  "check_list_header_id", :null => false
    t.string   "question"
    t.string   "response_type"
    t.string   "status"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "type_option"
    t.string   "default_type_option"
    t.string   "acceptable_values"
  end

  create_table "check_list_headers", :force => true do |t|
    t.string   "name"
    t.string   "cl_type"
    t.date     "start_date"
    t.date     "end_date"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "status",     :default => "Active"
    t.boolean  "is_default"
    t.integer  "company_id"
  end

  create_table "check_list_response_details", :force => true do |t|
    t.integer  "check_list_header_detail_id"
    t.integer  "check_list_response_header_id"
    t.boolean  "status",                                        :default => true
    t.string   "response",                      :limit => 2048
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "check_list_response_headers", :force => true do |t|
    t.integer  "check_list_header_id"
    t.string   "response_type"
    t.integer  "response_type_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "lat"
    t.string   "lng"
  end

  create_table "cities", :force => true do |t|
    t.string   "name",         :limit => 50
    t.string   "state",        :limit => 50
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "country_code", :limit => 2
    t.boolean  "active",                     :default => true
    t.boolean  "is_capital",                 :default => false
  end

  add_index "cities", ["name"], :name => "index_cities_on_name"

  create_table "city_aliases", :force => true do |t|
    t.string   "city",       :limit => 50
    t.string   "alias",      :limit => 50
    t.string   "state",      :limit => 50
    t.datetime "created_at",               :null => false
    t.datetime "updated_at",               :null => false
  end

  create_table "cod_payments", :force => true do |t|
    t.integer  "transport_order_id"
    t.decimal  "amount",              :precision => 12, :scale => 3
    t.boolean  "is_payment_received"
    t.string   "payment_mode"
    t.string   "ref1"
    t.string   "ref1_name"
    t.string   "ref2"
    t.string   "ref2_name"
    t.string   "ref3"
    t.string   "ref3_name"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                         :null => false
    t.datetime "updated_at",                                         :null => false
    t.string   "notes"
    t.string   "system_payment_mode"
  end

  create_table "companies", :force => true do |t|
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.string   "type"
    t.string   "tt_marketing_channel",                  :limit => 20
    t.boolean  "terms_and_conditions"
    t.string   "state",                                 :limit => 10,  :default => "created"
    t.string   "website"
    t.boolean  "is_booking_agent"
    t.string   "frequency_of_shipping"
    t.boolean  "show_names",                                           :default => false
    t.string   "logo_file_name"
    t.string   "logo_content_type"
    t.integer  "logo_file_size"
    t.datetime "logo_updated_at"
    t.boolean  "generate_customer_invoices"
    t.boolean  "generate_self_billing_invoices"
    t.boolean  "should_auto_book_requests"
    t.string   "cst_number",                            :limit => 25
    t.string   "st_number",                             :limit => 25
    t.boolean  "generate_documentation_info",                          :default => false
    t.boolean  "is_payment_enabled",                                   :default => false
    t.boolean  "is_mediator",                                          :default => false
    t.boolean  "is_transporter",                                       :default => false
    t.boolean  "is_fleet_owner",                                       :default => false
    t.boolean  "is_broker",                                            :default => false
    t.string   "outbound_api_url",                      :limit => 150
    t.string   "email_notification_sender_id"
    t.string   "theme",                                 :limit => 32
    t.string   "short_code",                            :limit => 25
    t.string   "host_url",                              :limit => 127
    t.string   "sms_sender_id",                         :limit => 6
    t.string   "password_scheme",                       :limit => 24
    t.string   "code",                                  :limit => 64
    t.string   "gps_integration_class",                 :limit => 48
    t.string   "tracking_url_scheme"
    t.integer  "ready_for_pickup_interval"
    t.string   "tracking_integration_class"
    t.float    "curvature"
    t.float    "default_average_kms_per_day"
    t.boolean  "validate_vehicle_type",                                :default => false
    t.boolean  "accepted_term_required",                               :default => false
    t.integer  "appointment_lead_days"
    t.string   "accounting_category"
    t.string   "vertical"
    t.boolean  "analytics_enabled"
    t.boolean  "shipment_should_have_customer_rate",                   :default => false
    t.boolean  "shipment_should_have_vendor_rate",                     :default => false
    t.boolean  "shipment_should_have_service_lane",                    :default => false
    t.integer  "password_expiration_interval"
    t.integer  "lr_range_inherit_from_company_id"
    t.boolean  "seal_number_not_required",                             :default => false
    t.string   "sms_integration_class"
    t.string   "eta_based_on"
    t.boolean  "is_generic_customer"
    t.string   "consignor_address_type"
    t.string   "consignee_address_type"
    t.boolean  "system_generated_code",                                :default => false
    t.boolean  "compute_google_based_eta",                             :default => false
    t.float    "unloading_hours"
    t.string   "company_ref1"
    t.string   "company_ref2"
    t.string   "company_ref3"
    t.integer  "company_group_id"
    t.date     "customer_book_closure_date"
    t.string   "payment_terms"
    t.string   "eway_bill_process_requirement"
    t.string   "eway_api_integration_class_name"
    t.boolean  "create_trip_always_for_vehicle_indent",                :default => false
    t.string   "provision_cycle_period"
    t.integer  "provision_cycle_starting_date"
    t.boolean  "customer_delivery_feedback_required",                  :default => false
    t.boolean  "revenue_provision_required",                           :default => false
    t.boolean  "cost_provision_required",                              :default => false
    t.boolean  "can_request_revise_invoice",                           :default => false
    t.boolean  "auto_recompute_eta",                                   :default => false
    t.string   "auto_book_procurement"
    t.string   "e_invoice_integration_class"
    t.string   "time_zone"
    t.string   "route_planning_api_integration_class"
    t.text     "lr_invoice_number_uniqueness_by"
    t.integer  "sso_config_id"
    t.boolean  "delivery_verification_required"
    t.string   "ptl_tracking_integration_class"
    t.boolean  "allow_ewb_ownership_transfer"
    t.boolean  "use_acft",                                             :default => false
    t.string   "gst_pan_number_validation_type",                       :default => "none"
    t.string   "company_type"
    t.integer  "default_tds_percentage_id"
    t.string   "digital_signature_adapter"
    t.string   "legal_entity_name"
    t.string   "legal_entity_type"
    t.integer  "company_association_id"
  end

  add_index "companies", ["name"], :name => "index_companies_on_name"
  add_index "companies", ["type"], :name => "index_companies_on_type"

  create_table "company_analytics_configs", :force => true do |t|
    t.string   "analytics_base_url",             :limit => 100
    t.string   "api_key",                        :limit => 100
    t.string   "analytics_company_admin_user",   :limit => 50
    t.string   "analytics_company_admin_passwd", :limit => 50
    t.text     "config_json"
    t.integer  "company_id"
    t.boolean  "analytics_enabled"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                    :null => false
    t.datetime "updated_at",                                    :null => false
  end

  add_index "company_analytics_configs", ["company_id"], :name => "index_company_analytics_configs_on_company_id"

  create_table "company_associations", :force => true do |t|
    t.string   "name"
    t.datetime "created_at", :null => false
    t.datetime "updated_at", :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "company_groups", :force => true do |t|
    t.string   "name"
    t.string   "company_type"
    t.integer  "holder_id"
    t.string   "description"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",   :null => false
    t.datetime "updated_at",   :null => false
  end

  create_table "company_privileges", :force => true do |t|
    t.string   "name"
    t.string   "description",              :limit => 400
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "privilege_classification"
  end

  add_index "company_privileges", ["name"], :name => "index_company_privileges_on_name"

  create_table "company_relations", :force => true do |t|
    t.integer  "first_company_id"
    t.integer  "second_company_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.boolean  "is_primary_customer"
  end

  add_index "company_relations", ["first_company_id"], :name => "index_company_relations_on_first_company_id"

  create_table "company_relationships", :force => true do |t|
    t.integer  "vendor_id"
    t.integer  "customer_id"
    t.boolean  "is_primary_customer",                        :default => false
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.boolean  "is_vendor_an_intermediary",                  :default => false
    t.boolean  "track_inventory"
    t.string   "billing_cycle",                :limit => 24
    t.boolean  "always_bill_with_service_tax",               :default => false
  end

  add_index "company_relationships", ["customer_id"], :name => "index_company_relationships_on_customer_id"
  add_index "company_relationships", ["vendor_id"], :name => "index_company_relationships_on_vendor_id"

  create_table "conditions", :force => true do |t|
    t.string   "condition_name"
    t.text     "condition_attrs"
    t.integer  "shipx_customer_id"
    t.integer  "condition_implementation_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                  :null => false
    t.datetime "updated_at",                  :null => false
  end

  create_table "consignment_contents", :force => true do |t|
    t.string   "description"
    t.decimal  "units",                               :precision => 12, :scale => 3
    t.string   "unit_type"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "request_id"
    t.string   "length"
    t.string   "width"
    t.string   "height"
    t.decimal  "dimensional_weight",                  :precision => 12, :scale => 3
    t.string   "dimensional_uom"
    t.integer  "original_request_id"
    t.integer  "product_id"
    t.string   "inventory_reference"
    t.string   "delivery_order_number"
    t.decimal  "weight",                              :precision => 12, :scale => 3
    t.string   "weight_measure",        :limit => 10
  end

  add_index "consignment_contents", ["request_id"], :name => "index_consignment_contents_on_quote_id"

  create_table "consignment_holds", :force => true do |t|
    t.string  "hold_type"
    t.integer "lr_id"
    t.string  "remarks"
    t.integer "reason_code_id"
  end

  add_index "consignment_holds", ["lr_id"], :name => "index_consignment_holds_on_lr_id"

  create_table "consignment_invoices", :force => true do |t|
    t.integer  "lr_id"
    t.string   "delivery_order_number"
    t.integer  "shipper_id"
    t.string   "invoice_number"
    t.date     "invoice_date"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.decimal  "invoice_value",                              :precision => 12, :scale => 3
    t.string   "eway_bill_number"
    t.string   "consolidate_eway_bill_number"
    t.datetime "eway_bill_expiry_date"
    t.string   "added_by",                     :limit => 10
    t.decimal  "weight",                                     :precision => 12, :scale => 3
    t.string   "weight_measure",               :limit => 15
    t.decimal  "volumetric_weight",                          :precision => 12, :scale => 3
    t.string   "volumetric_weight_measure",    :limit => 15
    t.decimal  "cod_amount",                                 :precision => 12, :scale => 3
    t.decimal  "pickable_units",                             :precision => 12, :scale => 3
    t.string   "eway_bill_status"
    t.boolean  "exempt_eway_bill_process",                                                  :default => false
    t.string   "ewb_owner_name"
    t.integer  "ewb_owner_id"
  end

  add_index "consignment_invoices", ["eway_bill_expiry_date"], :name => "index_consignment_invoices_on_eway_bill_expiry_date"
  add_index "consignment_invoices", ["eway_bill_status"], :name => "index_consignment_invoices_on_eway_bill_status"

  create_table "content_charge_lines", :force => true do |t|
    t.integer "lr_content_id"
    t.integer "charge_line_item_id"
    t.integer "product_category_id"
  end

  add_index "content_charge_lines", ["charge_line_item_id"], :name => "index_content_charge_lines_on_charge_line_item_id"
  add_index "content_charge_lines", ["lr_content_id"], :name => "index_content_charge_lines_on_lr_content_id"

  create_table "contract_distances", :force => true do |t|
    t.string   "name"
    t.integer  "contract_id"
    t.float    "added_percentage"
    t.integer  "sequence"
    t.boolean  "is_checked"
    t.datetime "created_at",       :null => false
    t.datetime "updated_at",       :null => false
  end

  create_table "contracts", :force => true do |t|
    t.string   "name"
    t.date     "start_date"
    t.date     "end_date"
    t.integer  "provided_service_option_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "vendor_id"
    t.integer  "customer_id"
    t.integer  "creator_company_id"
    t.decimal  "gc_or_lr_charge",                                              :precision => 12, :scale => 3
    t.text     "notes"
    t.integer  "credit_days"
    t.boolean  "is_shipper_risk",                                                                             :default => false
    t.boolean  "is_cost_plus_model",                                                                          :default => false
    t.boolean  "is_payment_passing_through"
    t.integer  "request_id"
    t.decimal  "weight_per_cft",                                               :precision => 12, :scale => 3
    t.decimal  "cost_plus_percentage",                                         :precision => 12, :scale => 3, :default => 0.0
    t.string   "when_to_invoice",                                                                             :default => "delivered_with_pod"
    t.string   "invoice_group",                                                                               :default => ""
    t.string   "billing_cycle_period",                                                                        :default => "monthly"
    t.integer  "billing_cycle_number_of_invoices_in_the_period",                                              :default => 1
    t.integer  "billing_cycle_starting_day",                                                                  :default => 1
    t.integer  "billing_cycle_starting_date",                                                                 :default => 1
    t.string   "defined_by",                                                                                  :default => "truck"
    t.boolean  "is_defined_by_consignment"
    t.boolean  "set_by_fuel",                                                                                 :default => false
    t.decimal  "base_fuel_price",                                              :precision => 12, :scale => 3
    t.decimal  "upper_rate_revision_point",                                    :precision => 12, :scale => 3
    t.decimal  "lower_rate_revision_point",                                    :precision => 12, :scale => 3
    t.decimal  "upper_rate_revision_val",                                      :precision => 12, :scale => 3
    t.decimal  "lower_rate_revision_val",                                      :precision => 12, :scale => 3
    t.string   "revision_unit"
    t.integer  "fuel_location_id"
    t.integer  "invoice_from_id"
    t.integer  "invoice_to_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.boolean  "trip_level_charge_required",                                                                  :default => false
    t.string   "invoice_print_group",                                                                         :default => ""
    t.string   "cost_center"
    t.string   "profit_center"
    t.string   "business_area"
    t.boolean  "is_taxable"
    t.string   "payment_mode"
    t.integer  "original_shipper_id"
    t.integer  "lane_id"
    t.boolean  "can_accumulate_revision"
    t.datetime "fuel_effective_date"
    t.string   "status",                                                                                      :default => "created"
    t.date     "suspended_at"
    t.string   "rounding_logic",                                 :limit => 1
    t.string   "attached_vehicle_period",                        :limit => 50
    t.string   "free_km_period",                                 :limit => 50
    t.integer  "calendar_id"
    t.decimal  "free_hours_per_day",                                           :precision => 12, :scale => 3
    t.boolean  "is_adhoc",                                                                                    :default => false
    t.string   "fuel_type",                                      :limit => 50
    t.integer  "inherited_from_contract_id"
    t.boolean  "rate_by_heaviest_load"
    t.integer  "internal_order_id"
    t.string   "when_to_provision",                                                                           :default => "delivered"
    t.string   "payment_terms"
    t.string   "category"
    t.integer  "priority"
    t.string   "fuel_location_type"
    t.string   "average_revision_cycle_period"
    t.date     "next_revision_date"
    t.boolean  "automatic_charge_revision_required",                                                          :default => false
    t.string   "revision_charge_type"
    t.string   "increment_slab_type"
    t.float    "base_dpi_increment"
    t.float    "base_dpi_decrement"
    t.float    "increment_slab_value"
    t.string   "increment_slab_roundoff_type"
    t.float    "rate_per_slab"
    t.string   "rate_change_type"
    t.integer  "pod_destination_facility_id"
    t.integer  "bill_processing_facility_id"
    t.integer  "accounting_facility_id"
    t.integer  "additional_charge_inherited_from_contract_id"
    t.integer  "original_shipper_group_id"
  end

  add_index "contracts", ["customer_id", "vendor_id", "provided_service_option_id"], :name => "idx_contracts_on_customer_vendor_provided_service_op"
  add_index "contracts", ["request_id"], :name => "index_contracts_on_request_id"

  create_table "coordinate_pairs", :force => true do |t|
    t.string   "name"
    t.integer  "service_provider_id"
    t.integer  "origin_coordinate_id"
    t.integer  "destination_coordinate_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "type",                                       :limit => 20
    t.decimal  "map_distance",                                             :precision => 12, :scale => 3
    t.integer  "origin_region_radius"
    t.integer  "destination_region_radius"
    t.boolean  "should_consider_enroute_locations_old_flag",                                              :default => true
    t.integer  "customer_contract_id"
    t.integer  "creator_company_id"
    t.string   "enroute_location_type",                      :limit => 30
    t.boolean  "is_service_lane",                                                                         :default => true
    t.boolean  "is_operation_lane",                                                                       :default => true
    t.boolean  "any_location_in_origin_city",                                                             :default => false
    t.boolean  "any_location_in_origin_state",                                                            :default => false
    t.boolean  "any_location_in_destination_city",                                                        :default => false
    t.boolean  "any_location_in_destination_state",                                                       :default => false
    t.boolean  "is_contract_lane"
    t.boolean  "is_pickup_lane"
    t.boolean  "is_delivery_lane"
    t.boolean  "is_line_haul_lane"
    t.boolean  "is_outsourced_delivery_lane",                                                             :default => false
    t.boolean  "is_planner_lane",                                                                         :default => false
    t.boolean  "trip_level_billing",                                                                      :default => false
    t.string   "consider_permit_hold",                       :limit => 1
    t.integer  "shipper_id"
    t.boolean  "trip_settlement_required",                                                                :default => false
    t.string   "origin_city",                                :limit => 50
    t.string   "origin_state",                               :limit => 50
    t.string   "destination_city",                           :limit => 50
    t.string   "destination_state",                          :limit => 50
    t.string   "lane_priority",                              :limit => 32
    t.string   "consider_draft_lr",                                                                       :default => "N"
    t.boolean  "is_round_trip"
    t.boolean  "operate_from_pickup_location",                                                            :default => true
    t.integer  "default_trip_service_id"
    t.boolean  "vehicle_request_only",                                                                    :default => false
    t.boolean  "consider_aggregate_stop_distance",                                                        :default => false
    t.boolean  "delivery_by_package_scan",                                                                :default => false
    t.boolean  "is_generic_lane",                                                                         :default => false
    t.boolean  "recompute_transit_time_for_pick_branch"
    t.boolean  "recompute_transit_time_for_delivery_branch"
    t.boolean  "is_feeder_lane"
    t.integer  "company_group_id"
    t.boolean  "is_seal_not_required",                                                                    :default => false
    t.string   "route_planning_status"
    t.integer  "appointment_slot_id"
    t.boolean  "transit_points_extended"
    t.boolean  "transit_time_extended"
  end

  add_index "coordinate_pairs", ["customer_contract_id"], :name => "index_coordinate_pairs_on_customer_contract_id"
  add_index "coordinate_pairs", ["service_provider_id"], :name => "index_coordinate_pairs_on_service_provider_id"

  create_table "coordinates", :force => true do |t|
    t.string   "address_line1"
    t.string   "address_line2"
    t.string   "address_line3"
    t.string   "city",                   :limit => 50
    t.string   "state",                  :limit => 50
    t.string   "pin",                    :limit => 8
    t.decimal  "lat",                                   :precision => 10, :scale => 8
    t.decimal  "lng",                                   :precision => 10, :scale => 8
    t.string   "district",               :limit => 35
    t.integer  "coordinatable_id"
    t.string   "coordinatable_type",     :limit => 100
    t.string   "coordinatable_sub_type", :limit => 50
    t.string   "country_code",           :limit => 2
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "coordinates", ["coordinatable_type", "coordinatable_id"], :name => "index_coordinates_on_coordinatable_type_and_coordinatable_id"

  create_table "ct_groups", :force => true do |t|
    t.integer  "company_id"
    t.string   "name"
    t.string   "customers_list",     :default => "--- []\n"
    t.string   "vendors_list",       :default => "--- []\n"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "active",             :default => true
    t.integer  "sequence_number"
    t.integer  "account_manager_id"
  end

  add_index "ct_groups", ["company_id"], :name => "index_ct_groups_on_company_id"

  create_table "ct_operator_assignments", :force => true do |t|
    t.integer  "operator_id"
    t.date     "as_on"
    t.integer  "shift_id"
    t.integer  "group_id"
    t.datetime "checkin_at"
    t.datetime "checkout_at"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "customers_list", :default => "--- []\n"
  end

  add_index "ct_operator_assignments", ["shift_id", "group_id"], :name => "index_ct_operator_assignments_on_shift_id_and_group_id"
  add_index "ct_operator_assignments", ["shift_id", "operator_id"], :name => "index_ct_operator_assignments_on_shift_id_and_operator_id"

  create_table "ct_rosterings", :force => true do |t|
    t.integer  "operator_assignment_id"
    t.integer  "shift_id"
    t.date     "scheduled_on"
    t.datetime "created_at",             :null => false
    t.datetime "updated_at",             :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  add_index "ct_rosterings", ["operator_assignment_id", "scheduled_on"], :name => "index_ct_rosterings_on_operator_assignment_id_and_scheduled_on"
  add_index "ct_rosterings", ["operator_assignment_id", "shift_id"], :name => "index_ct_rosterings_on_operator_assignment_id_and_shift_id"

  create_table "ct_seat_assignments", :force => true do |t|
    t.integer  "group_id"
    t.integer  "shift_id"
    t.integer  "seat_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "ct_seat_assignments", ["shift_id", "group_id"], :name => "index_ct_seat_assignments_on_shift_id_and_group_id"
  add_index "ct_seat_assignments", ["shift_id", "seat_id"], :name => "index_ct_seat_assignments_on_shift_id_and_seat_id"

  create_table "ct_seats", :force => true do |t|
    t.integer  "company_id"
    t.string   "number",     :limit => 10
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "ct_seats", ["company_id"], :name => "index_ct_seats_on_company_id"

  create_table "ct_shifts", :force => true do |t|
    t.integer  "company_id"
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "active",     :default => true
  end

  add_index "ct_shifts", ["company_id"], :name => "index_ct_shifts_on_company_id"

  create_table "ct_sub_tasks", :force => true do |t|
    t.integer  "task_id"
    t.integer  "sub_trackable_id"
    t.string   "sub_trackable_type", :limit => 10
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_open",                          :default => true
    t.datetime "closed_at"
  end

  add_index "ct_sub_tasks", ["task_id"], :name => "index_ct_sub_tasks_on_task_id"

  create_table "ct_supervisor_assignments", :force => true do |t|
    t.integer  "user_id"
    t.integer  "group_id"
    t.integer  "shift_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "ct_supervisor_assignments", ["shift_id", "group_id"], :name => "index_ct_supervisor_assignments_on_shift_id_and_group_id"
  add_index "ct_supervisor_assignments", ["user_id"], :name => "index_ct_supervisor_assignments_on_user_id"

  create_table "ct_task_audits", :force => true do |t|
    t.integer  "task_id"
    t.string   "event"
    t.string   "activity"
    t.integer  "user_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "ct_task_audits", ["task_id"], :name => "index_ct_task_audits_on_task_id"

  create_table "ct_task_calendars", :force => true do |t|
    t.integer  "task_type_id"
    t.integer  "customer_id"
    t.integer  "transporter_id"
    t.string   "shifts"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "active",         :default => true
  end

  create_table "ct_task_types", :force => true do |t|
    t.integer  "company_id"
    t.string   "name"
    t.integer  "sam"
    t.boolean  "is_bulk"
    t.string   "module_method_name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "autoclose_allowed",                                  :default => false
    t.string   "task_priority",                        :limit => 10, :default => "normal"
    t.boolean  "active",                                             :default => true
    t.boolean  "auto_track_required",                                :default => false
    t.integer  "category"
    t.string   "completion_reason_category_code_type"
    t.string   "rejection_reason_category_code_type"
  end

  add_index "ct_task_types", ["company_id"], :name => "index_ct_task_types_on_company_id"

  create_table "ct_tasks", :force => true do |t|
    t.string   "reference"
    t.integer  "task_type_id"
    t.integer  "customer_id"
    t.string   "task_priority"
    t.datetime "start_no_earlier_than"
    t.integer  "transporter_id"
    t.integer  "trackable_id"
    t.string   "trackable_type",                         :limit => 25
    t.string   "valid_shifts"
    t.datetime "eta"
    t.integer  "group_id"
    t.integer  "operator_id"
    t.string   "status",                                 :limit => 15
    t.text     "notes"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "tracking_rule_id"
    t.datetime "closed_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "hold_type_id"
    t.boolean  "sub_task_exists"
    t.integer  "location_id"
    t.string   "location_name"
    t.integer  "vehicle_check_in_approval_task_type_id"
    t.integer  "closing_reason_code_id"
    t.integer  "hold_id"
    t.integer  "task_rule_id"
    t.string   "execution_status"
    t.string   "reapproval_task_id"
  end

  add_index "ct_tasks", ["creator_id", "created_at"], :name => "idx_ct_tasks_creator_id_created_time"
  add_index "ct_tasks", ["group_id", "status", "closed_at", "start_no_earlier_than", "operator_id"], :name => "idx_tasks1"
  add_index "ct_tasks", ["task_type_id", "status", "start_no_earlier_than"], :name => "idx_ct_tasks_task_type_id_status_start_time"

  create_table "ct_tracking_rules", :force => true do |t|
    t.integer  "company_id"
    t.string   "object_type",         :limit => 20
    t.integer  "customer_id"
    t.integer  "transporter_id"
    t.integer  "origin_city_id"
    t.integer  "destination_city_id"
    t.integer  "service_option_id"
    t.integer  "min_transit_days"
    t.integer  "rule_priority"
    t.integer  "task_type_id"
    t.string   "frequency_uom",       :limit => 8
    t.integer  "frequency_units"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "gps_tracked",         :limit => 6,  :default => "both"
    t.string   "trip_type",           :limit => 20
    t.boolean  "active",                            :default => true
  end

  add_index "ct_tracking_rules", ["company_id"], :name => "index_ct_tracking_rules_on_company_id"

  create_table "custom_privileges", :force => true do |t|
    t.string   "name",                                    :null => false
    t.string   "description",              :limit => 400, :null => false
    t.integer  "company_id",                              :null => false
    t.string   "privilege_classification"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                              :null => false
    t.datetime "updated_at",                              :null => false
  end

  add_index "custom_privileges", ["company_id", "name"], :name => "idx_custom_privileges_on_company_id_name", :unique => true

  create_table "custom_reports", :force => true do |t|
    t.string   "name"
    t.integer  "privilege_id"
    t.string   "report_url"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "custom_semaphores", :force => true do |t|
    t.string "sem_type", :null => false
    t.string "sem_key",  :null => false
  end

  add_index "custom_semaphores", ["sem_type", "sem_key"], :name => "index_custom_semaphores_on_sem_type_and_sem_key", :unique => true

  create_table "custom_templates", :force => true do |t|
    t.integer  "company_id"
    t.string   "custom_file_name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "template_type",       :limit => 50
    t.string   "template_name",       :limit => 256
    t.string   "reference_1"
    t.date     "start_date"
    t.date     "end_date"
    t.integer  "template_master_id"
    t.string   "content_template_id"
    t.string   "print_format_name"
  end

  add_index "custom_templates", ["company_id", "template_type", "template_name"], :name => "idx_custom_template_on_company_type_name"

  create_table "default_holds", :force => true do |t|
    t.integer  "company_id"
    t.integer  "hold_type_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "delayed_jobs", :force => true do |t|
    t.integer  "priority",        :default => 0
    t.integer  "attempts",        :default => 0
    t.text     "handler"
    t.text     "last_error"
    t.datetime "run_at"
    t.datetime "locked_at"
    t.datetime "failed_at"
    t.string   "locked_by"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "queue"
    t.string   "shipx_time_zone"
  end

  add_index "delayed_jobs", ["failed_at"], :name => "index_delayed_jobs_on_failed_at"

  create_table "deps_incident_details", :force => true do |t|
    t.integer  "deps_incident_id"
    t.string   "package_label"
    t.boolean  "is_new_label_generated", :default => false
    t.text     "notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                :null => false
    t.datetime "updated_at",                                :null => false
  end

  add_index "deps_incident_details", ["deps_incident_id"], :name => "index_deps_incident_details_on_deps_incident_id"
  add_index "deps_incident_details", ["package_label"], :name => "index_deps_incident_details_on_package_label"

  create_table "deps_incidents", :force => true do |t|
    t.integer  "facility_id"
    t.integer  "lr_id"
    t.integer  "manifest_id"
    t.string   "incident_type",      :limit => 50
    t.string   "status"
    t.integer  "assigned_user_id"
    t.boolean  "cof_requested",                    :default => false
    t.datetime "cof_requested_date"
    t.datetime "closed_date"
    t.text     "closed_notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                          :null => false
    t.datetime "updated_at",                                          :null => false
    t.text     "additional_notes"
    t.text     "closing_notes"
    t.integer  "units"
    t.boolean  "unit_level_deps"
    t.integer  "reason_for_closing"
    t.integer  "closed_by_uid"
  end

  add_index "deps_incidents", ["assigned_user_id"], :name => "index_deps_incidents_on_assigned_user_id"
  add_index "deps_incidents", ["facility_id"], :name => "index_deps_incidents_on_facility_id"
  add_index "deps_incidents", ["lr_id"], :name => "index_deps_incidents_on_lr_id"
  add_index "deps_incidents", ["manifest_id"], :name => "index_deps_incidents_on_manifest_id"
  add_index "deps_incidents", ["status"], :name => "index_deps_incidents_on_status"

  create_table "dock_records", :force => true do |t|
    t.integer  "facility_id"
    t.integer  "location_id"
    t.integer  "trip_id"
    t.integer  "vehicle_id"
    t.string   "status"
    t.datetime "created_at",  :null => false
    t.datetime "updated_at",  :null => false
  end

  create_table "docket_requests", :force => true do |t|
    t.integer  "requester_id"
    t.integer  "service_provider_id"
    t.integer  "range_id"
    t.integer  "requested_count"
    t.integer  "shipper_id"
    t.integer  "pickup_branch_id"
    t.integer  "provided_service_id"
    t.integer  "consignor_facility_id"
    t.string   "first_no_in_range"
    t.string   "last_no_in_range"
    t.string   "consignment_type"
    t.text     "input_params"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",            :null => false
    t.datetime "updated_at",            :null => false
  end

  create_table "document_sign_audits", :force => true do |t|
    t.integer  "attachment_id"
    t.string   "certificate_used"
    t.date     "date_signed"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",       :null => false
    t.datetime "updated_at",       :null => false
    t.string   "adapter_name"
  end

  create_table "documentations", :force => true do |t|
    t.string   "state",         :limit => 40
    t.string   "movement_type", :limit => 20
    t.string   "form_numbers"
    t.text     "remarks"
    t.text     "rule"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "country_code",  :limit => 2
  end

  add_index "documentations", ["state", "movement_type"], :name => "index_documentations_on_state_and_movement_type"

  create_table "driver_tracking_statuses", :force => true do |t|
    t.integer  "driver_id"
    t.integer  "challan_id"
    t.string   "driver_number"
    t.string   "tracking_status"
    t.datetime "closed_time"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "drivers", :force => true do |t|
    t.string   "name",                     :limit => 100
    t.string   "mobile_number",            :limit => 20
    t.string   "license"
    t.string   "licensecopy_file_name"
    t.string   "licensecopy_content_type"
    t.integer  "licensecopy_file_size"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "company_id"
    t.string   "pan_number"
    t.string   "aadhar_number"
    t.string   "bank_name"
    t.string   "account_number"
    t.string   "bank_branch"
    t.date     "licence_expiring_at"
    t.date     "date_of_birth"
  end

  add_index "drivers", ["id"], :name => "index_drivers_on_id"
  add_index "drivers", ["name"], :name => "index_drivers_on_name"

  create_table "dynamic_attached_vehicles", :force => true do |t|
    t.integer  "attached_vehicle_id"
    t.integer  "vehicle_id"
    t.integer  "service_provider_id"
    t.integer  "service_receiver_id"
    t.date     "attached_on"
    t.datetime "created_at",          :null => false
    t.datetime "updated_at",          :null => false
  end

  add_index "dynamic_attached_vehicles", ["attached_vehicle_id"], :name => "index_dynamic_attached_vehicles_on_attached_vehicle_id"

  create_table "entity_permissions", :force => true do |t|
    t.string   "permissioned_entity_type", :limit => 50
    t.integer  "permissioned_entity_id"
    t.integer  "company_id"
    t.integer  "facility_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "permission_bits"
    t.integer  "company_role_bits"
    t.integer  "facility_role_bits"
  end

  add_index "entity_permissions", ["permissioned_entity_type", "permissioned_entity_id"], :name => "permissioned_entity"

  create_table "eta_computation_jobs", :force => true do |t|
    t.integer  "event_id"
    t.string   "status"
    t.integer  "eta_computable_obj_id"
    t.string   "eta_computable_obj_type"
    t.datetime "event_time"
    t.decimal  "lat",                     :precision => 10, :scale => 8
    t.decimal  "lng",                     :precision => 10, :scale => 8
    t.datetime "created_at",                                             :null => false
    t.datetime "updated_at",                                             :null => false
  end

  create_table "event_master_records", :force => true do |t|
    t.string   "name",                          :limit => 50
    t.string   "entity_type",                   :limit => 50
    t.integer  "sequence_number"
    t.boolean  "is_selectable_from_ui",                       :default => true
    t.integer  "notification_master_record_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "event_master_records", ["entity_type"], :name => "index_event_master_records_on_entity_type"
  add_index "event_master_records", ["id"], :name => "index_event_master_records_on_id"

  create_table "event_notification_audits", :force => true do |t|
    t.integer  "event_id"
    t.string   "channel_type", :limit => 20
    t.string   "sent_to"
    t.boolean  "is_processed"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "event_notification_audits", ["event_id"], :name => "index_event_notification_audits_on_event_id"

  create_table "event_notification_subscriptions", :force => true do |t|
    t.integer  "notification_master_record_id"
    t.integer  "company_id"
    t.string   "role_type",                     :limit => 50
    t.string   "company_role_type",             :limit => 20
    t.boolean  "by_email"
    t.boolean  "by_sms"
    t.boolean  "by_shipx_message"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "by_api"
    t.boolean  "by_custom"
  end

  add_index "event_notification_subscriptions", ["company_id"], :name => "index_event_notification_subscriptions_on_company_id"
  add_index "event_notification_subscriptions", ["notification_master_record_id"], :name => "index_notification_subscriptions_master_id"

  create_table "event_types_privilege_groups", :force => true do |t|
    t.integer  "privilege_group_id"
    t.boolean  "can_create"
    t.integer  "event_master_record_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "event_types_privilege_groups", ["privilege_group_id", "event_master_record_id"], :name => "idx_event_types_privilege_groups_on_group_event_master"

  create_table "events", :force => true do |t|
    t.string   "eventable_type"
    t.integer  "eventable_id"
    t.string   "description"
    t.string   "event_severity"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "event_type",                 :limit => 50
    t.string   "reported_by",                :limit => 100
    t.string   "event_location",             :limit => 100
    t.datetime "occurred_at"
    t.integer  "event_location_facility_id"
    t.integer  "event_master_record_id"
    t.boolean  "is_notifiable",                                                            :default => false
    t.float    "temperature"
    t.decimal  "lat",                                       :precision => 10, :scale => 7
    t.decimal  "lng",                                       :precision => 10, :scale => 7
  end

  add_index "events", ["eventable_id", "eventable_type"], :name => "index_events_on_eventable_id_and_eventable_type"

  create_table "eway_apis", :force => true do |t|
    t.integer  "lr_id"
    t.string   "invoice_number"
    t.string   "eway_bill_number"
    t.string   "api_state",                                          :default => "unprocessed"
    t.text     "response"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                                                    :null => false
    t.datetime "updated_at",                                                                    :null => false
    t.string   "api_process_type"
    t.decimal  "actual_distance",     :precision => 12, :scale => 3
    t.integer  "sub_manifest_id"
    t.text     "filter_data_json"
    t.string   "last_known_location"
    t.boolean  "is_completed",                                       :default => false
  end

  create_table "extensions", :force => true do |t|
    t.string   "extension_point"
    t.string   "role"
    t.integer  "company_id"
    t.string   "class_name"
    t.string   "method_name"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "extension_point_type"
    t.integer  "managed_by_company_id"
    t.string   "description"
  end

  create_table "facilities", :force => true do |t|
    t.string   "name"
    t.string   "phone_number"
    t.integer  "company_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "address_line1"
    t.string   "address_line2"
    t.string   "address_line3"
    t.string   "city",                                           :limit => 50
    t.string   "state",                                          :limit => 50
    t.string   "pin",                                            :limit => 8
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.string   "fax_number",                                     :limit => 20
    t.boolean  "is_primary"
    t.boolean  "is_address_book"
    t.boolean  "is_ship_to_address",                                           :default => false
    t.boolean  "is_ship_from_address",                                         :default => false
    t.integer  "primary_user_id"
    t.boolean  "is_booking_address",                                           :default => false
    t.string   "district",                                       :limit => 30
    t.integer  "facility_category_id"
    t.boolean  "provides_weighing_service",                                    :default => false
    t.string   "tin",                                            :limit => 25
    t.boolean  "track_inventory"
    t.boolean  "is_trans_shipment_facility",                                   :default => false
    t.integer  "inventory_facility_id"
    t.boolean  "track_inventory_by_location"
    t.string   "country_code",                                   :limit => 2
    t.string   "printer",                                                      :default => "none"
    t.string   "code",                                           :limit => 64
    t.boolean  "is_product_invoice_required_for_consignments",                 :default => false
    t.boolean  "is_consignment_value_required_for_consignments",               :default => false
    t.boolean  "is_ref1_required_for_consignments",                            :default => false
    t.boolean  "is_ref2_required_for_consignments",                            :default => false
    t.integer  "geo_fence_radius"
    t.string   "gst_no"
    t.integer  "invoice_facility_id"
    t.string   "theme"
    t.integer  "managed_by_company_id"
    t.boolean  "system_generated_code",                                        :default => false
    t.float    "unloading_hours"
    t.string   "facility_ref1"
    t.string   "facility_ref2"
    t.string   "facility_ref3"
    t.boolean  "is_invoice_facility"
    t.integer  "parent_facility_id"
    t.string   "accounting_code"
    t.boolean  "lat_lng_updated_manually"
    t.string   "created_through"
    t.string   "updated_through"
    t.string   "payment_terms"
    t.boolean  "can_record_deps_incidents"
    t.boolean  "manual_gate_check_in_mandatory",                               :default => false
    t.boolean  "manual_gate_check_out_mandatory",                              :default => false
    t.boolean  "allow_vehicles_not_assigned_to_trip",                          :default => false
    t.boolean  "allow_users_to_reject_gate_check_in",                          :default => false
    t.boolean  "is_sez",                                                       :default => false
    t.integer  "pickup_region_id"
    t.integer  "delivery_region_id"
    t.integer  "area_office_facility_id"
    t.integer  "regional_office_facility_id"
    t.string   "tan_no"
    t.integer  "invoice_range_inherited_from_facility_id"
  end

  add_index "facilities", ["city"], :name => "index_facilities_on_city"
  add_index "facilities", ["company_id", "city"], :name => "index_facilities_on_company_id_and_city"
  add_index "facilities", ["inventory_facility_id"], :name => "index_facilities_on_inventory_facility_id"

  create_table "facility_checklists", :force => true do |t|
    t.integer  "check_list_header_id"
    t.integer  "facility_id"
    t.string   "cl_type"
    t.datetime "created_at",           :null => false
    t.datetime "updated_at",           :null => false
  end

  create_table "facility_users", :force => true do |t|
    t.integer  "facility_id"
    t.integer  "user_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "facility_users", ["facility_id"], :name => "index_facility_users_on_facility_id"
  add_index "facility_users", ["user_id"], :name => "index_facility_users_on_user_id"

  create_table "file_uploads", :force => true do |t|
    t.string   "document_file_name"
    t.string   "document_content_type"
    t.integer  "document_file_size"
    t.datetime "document_updated_at"
    t.string   "action"
    t.string   "status",                       :limit => 15
    t.integer  "shipper_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "error_file_path"
    t.integer  "import_translation_header_id"
    t.string   "reference_id"
  end

  create_table "freight_charge_revisions", :force => true do |t|
    t.integer  "contract_id"
    t.string   "name"
    t.datetime "effective_date"
    t.string   "uom",                                           :default => "Absolute"
    t.string   "charge_sign",                                   :default => "+"
    t.decimal  "charge",         :precision => 12, :scale => 3
    t.text     "notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "fuel_charges", :force => true do |t|
    t.datetime "recorded_date"
    t.integer  "fuel_location_id"
    t.decimal  "base_fuel_price",                   :precision => 12, :scale => 3
    t.boolean  "processed",                                                        :default => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "service_provider_id"
    t.string   "location_ref1"
    t.string   "location_ref2"
    t.string   "location_ref3"
    t.string   "fuel_type",           :limit => 50
    t.string   "fuel_location_type"
  end

  create_table "fuel_location_details", :force => true do |t|
    t.integer  "fuel_location_id"
    t.string   "location_name"
    t.integer  "location_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",       :null => false
    t.datetime "updated_at",       :null => false
  end

  create_table "fuel_locations", :force => true do |t|
    t.string   "name"
    t.text     "description"
    t.integer  "company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",  :null => false
    t.datetime "updated_at",  :null => false
  end

  create_table "gates", :force => true do |t|
    t.string   "name"
    t.integer  "facility_id"
    t.boolean  "check_in_allowed"
    t.boolean  "check_out_allowed"
    t.datetime "created_at",        :null => false
    t.datetime "updated_at",        :null => false
  end

  create_table "gps_devices", :force => true do |t|
    t.integer  "service_provider_id"
    t.string   "identifier",          :limit => 256
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "phone_number",        :limit => 20
    t.string   "data_provider",       :limit => 64
    t.string   "reference_number"
    t.boolean  "sim_based",                          :default => false
  end

  create_table "group_assignments", :force => true do |t|
    t.integer  "user_id"
    t.integer  "group_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "hold_type_task_types", :force => true do |t|
    t.integer  "hold_type_id"
    t.integer  "task_type_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "hold_types", :force => true do |t|
    t.string   "hold_type"
    t.string   "description"
    t.string   "entity_type"
    t.string   "logic_type"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "holds", :force => true do |t|
    t.integer  "hold_type_id"
    t.integer  "entityable_id"
    t.string   "entityable_type"
    t.string   "remarks"
    t.integer  "reason_code_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "hub_company_relationships", :force => true do |t|
    t.integer  "vendor_id"
    t.integer  "hub_company_id"
    t.datetime "created_at",     :null => false
    t.datetime "updated_at",     :null => false
  end

  create_table "hubs", :force => true do |t|
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "import_translation_details", :force => true do |t|
    t.integer  "import_translation_header_id"
    t.string   "field"
    t.string   "field_type"
    t.string   "field_value"
    t.datetime "created_at",                   :null => false
    t.datetime "updated_at",                   :null => false
  end

  create_table "import_translation_headers", :force => true do |t|
    t.integer  "company_id"
    t.string   "import_type"
    t.string   "template_name"
    t.datetime "created_at",    :null => false
    t.datetime "updated_at",    :null => false
  end

  create_table "internal_consignment_pods", :force => true do |t|
    t.integer  "lr_id"
    t.string   "status"
    t.integer  "pod_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at", :null => false
    t.datetime "updated_at", :null => false
  end

  create_table "internal_orders", :force => true do |t|
    t.string   "number",                                 :limit => 50
    t.string   "description"
    t.string   "status",                                 :limit => 25
    t.integer  "customer_id"
    t.integer  "vendor_id"
    t.date     "start_date"
    t.date     "end_date"
    t.integer  "provided_service_id"
    t.string   "profit_center"
    t.string   "cost_center"
    t.string   "business_area"
    t.integer  "invoice_facility_id"
    t.string   "invoice_facility_name"
    t.string   "invoice_facility_state"
    t.string   "plant"
    t.string   "branch_name"
    t.string   "location_name"
    t.string   "controlling_area"
    t.string   "delivery_address"
    t.string   "company_code",                           :limit => 25
    t.string   "project_manager_name"
    t.string   "order_type"
    t.string   "order_category"
    t.string   "statistical"
    t.string   "primary_vertical"
    t.string   "secondary_vertical"
    t.string   "network_vertical"
    t.string   "industry"
    t.string   "opportunity"
    t.string   "group"
    t.string   "group_extension"
    t.string   "cluster"
    t.string   "tax_classification_for_output_services"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                           :null => false
    t.datetime "updated_at",                                           :null => false
    t.integer  "service_category_id"
    t.string   "sub_activity"
  end

  add_index "internal_orders", ["number", "customer_id"], :name => "index_internal_orders_on_number_and_customer_id"

  create_table "inventories", :force => true do |t|
    t.integer  "manufacturer_id"
    t.integer  "product_id"
    t.integer  "owner_id"
    t.integer  "facility_id"
    t.decimal  "quantity",                          :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "lock_version",                                                     :default => 0
    t.string   "location"
    t.string   "inventory_reference",                                              :default => "", :null => false
    t.string   "fifo_no",             :limit => 12
  end

  add_index "inventories", ["product_id", "owner_id", "facility_id", "location", "inventory_reference"], :name => "unique_inventory_index", :unique => true

  create_table "inventory_audits", :force => true do |t|
    t.integer  "manufacturer_id"
    t.integer  "product_id"
    t.integer  "owner_id"
    t.integer  "facility_id"
    t.string   "operation",            :limit => 15
    t.string   "reason_code",          :limit => 15
    t.integer  "manifest_id"
    t.integer  "consignment_id"
    t.string   "additional_reference", :limit => 50
    t.string   "adjustment_notes"
    t.datetime "operation_date"
    t.decimal  "quantity_before",                    :precision => 12, :scale => 3
    t.decimal  "quantity_after",                     :precision => 12, :scale => 3
    t.decimal  "tran_quantity",                      :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "location"
    t.string   "inventory_reference",                                               :default => "", :null => false
    t.string   "fifo_no",              :limit => 12
  end

  create_table "invoice_charge_line_items", :force => true do |t|
    t.integer  "invoice_id"
    t.string   "charge_type",       :limit => 30,                                                  :null => false
    t.decimal  "additional_charge",                :precision => 12, :scale => 3
    t.decimal  "tax_amount",                       :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "cess1_name",        :limit => 256
    t.decimal  "cess1_amount",                     :precision => 12, :scale => 3
    t.string   "cess2_name",        :limit => 256
    t.decimal  "cess2_amount",                     :precision => 12, :scale => 3
    t.float    "cess1_rate",                                                      :default => 0.0
    t.float    "cess2_rate",                                                      :default => 0.0
  end

  add_index "invoice_charge_line_items", ["invoice_id"], :name => "index_invoice_charge_line_items_on_invoice_id"

  create_table "invoice_facility_groups", :force => true do |t|
    t.integer  "company_relationship_id"
    t.string   "name",                           :default => ""
    t.string   "service_provider_facility_list", :default => "--- []\n"
    t.string   "shipper_facility_list",          :default => "--- []\n"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "invoice_facility_groups", ["company_relationship_id"], :name => "idx_invoice_facility_groups_1"

  create_table "invoice_minimum_charges", :force => true do |t|
    t.integer  "vendor_id"
    t.integer  "customer_id"
    t.integer  "vendor_facility_id"
    t.string   "charge_type",        :limit => 30,                                :null => false
    t.decimal  "fixed_charge",                     :precision => 12, :scale => 3
    t.decimal  "minimum_charge",                   :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "invoices", :force => true do |t|
    t.string   "number",                       :limit => 40
    t.datetime "invoice_date"
    t.datetime "due_date"
    t.datetime "submitted_at"
    t.decimal  "total_charge",                               :precision => 12, :scale => 3
    t.string   "status",                       :limit => 64
    t.integer  "customer_id"
    t.integer  "vendor_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "customer_facility_id"
    t.integer  "vendor_facility_id"
    t.string   "billing_cycle_code"
    t.string   "invoice_group"
    t.string   "invoice_facility_group"
    t.string   "maker",                                                                     :default => "auto"
    t.string   "invoice_addressline_1"
    t.string   "invoice_addressline_2"
    t.string   "invoice_addressline_3"
    t.string   "invoice_city",                 :limit => 50
    t.string   "invoice_state",                :limit => 50
    t.string   "invoice_pincode",              :limit => 8
    t.string   "additional_notes_1"
    t.string   "additional_notes_2"
    t.string   "additional_notes_3"
    t.text     "closing_notes"
    t.boolean  "publish_to_vendor",                                                         :default => false
    t.boolean  "publish_to_customer",                                                       :default => false
    t.integer  "provided_service_option_id"
    t.string   "print_group"
    t.text     "rejection_notes"
    t.boolean  "can_recompute_tax",                                                         :default => true
    t.integer  "shipper_id"
    t.boolean  "pod_zip_in_progress",                                                       :default => false
    t.string   "customer_ref_number"
    t.boolean  "is_generic_customer_invoice"
    t.string   "customer_gst_number"
    t.string   "vendor_gst_number"
    t.string   "company_name"
    t.integer  "override_pso_id"
    t.boolean  "tax_exempt"
    t.string   "cost_center"
    t.string   "payment_terms"
    t.string   "invoice_ref1"
    t.string   "invoice_ref2"
    t.string   "invoice_ref3"
    t.boolean  "revise_requested",                                                          :default => false
    t.string   "e_invoice_number"
    t.text     "e_invoice_code"
    t.string   "e_invoice_status"
    t.datetime "e_invoice_cancel_expire_date"
    t.string   "e_invoice_cancel_reason"
    t.string   "e_invoice_cancel_remark"
    t.text     "submission_notes"
    t.boolean  "is_shipx_generated_invoice",                                                :default => true
    t.integer  "credit_ledger_id"
    t.integer  "transport_order_contract_id"
    t.string   "invoice_type"
    t.integer  "credit_or_debit_reason_code"
    t.integer  "possible_recovery_option"
  end

  add_index "invoices", ["customer_id"], :name => "index_invoices_on_customer_id"
  add_index "invoices", ["shipper_id"], :name => "index_invoices_on_shipper_id"
  add_index "invoices", ["vendor_id"], :name => "index_invoices_on_vendor_id"

  create_table "lane_addnl_attrs", :force => true do |t|
    t.integer  "lane_id"
    t.string   "location_type", :limit => 12
    t.boolean  "include",                     :default => true
    t.string   "pin",           :limit => 8
    t.string   "city",          :limit => 50
    t.string   "state",         :limit => 50
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "country_code",  :limit => 2
  end

  add_index "lane_addnl_attrs", ["lane_id"], :name => "index_lane_addnl_attrs_on_lane_id"

  create_table "lane_planning_attributes", :force => true do |t|
    t.integer  "lane_id"
    t.integer  "truck_category_id"
    t.decimal  "cluster_radius",                        :precision => 10, :scale => 0
    t.string   "planning_algorithm"
    t.boolean  "auto_create_trip",                                                     :default => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "no_of_vehicles"
    t.boolean  "compute_trip_distance",                                                :default => false
    t.boolean  "consider_pickup_points_only_consignor",                                :default => true
    t.boolean  "consider_drop_points_only_consignee",                                  :default => true
    t.boolean  "route_planning_required",                                              :default => false
  end

  create_table "lane_service_providers", :force => true do |t|
    t.integer  "lane_id"
    t.integer  "service_provider_id"
    t.integer  "priority",            :default => 9999
    t.datetime "created_at",                            :null => false
    t.datetime "updated_at",                            :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "lane_services", :force => true do |t|
    t.integer  "lane_id"
    t.integer  "provided_service_option_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "transit_days"
    t.integer  "service_option_id"
    t.integer  "transit_hours"
  end

  add_index "lane_services", ["lane_id"], :name => "index_lane_services_on_lane_id"

  create_table "lane_truck_types", :force => true do |t|
    t.integer  "lane_service_id"
    t.integer  "truck_category_id"
    t.integer  "transit_days"
    t.integer  "transit_hours"
    t.datetime "created_at",        :null => false
    t.datetime "updated_at",        :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  create_table "ledger_entries", :force => true do |t|
    t.integer  "ledger_id"
    t.integer  "ledger_entry_entity_id"
    t.string   "entry_type",               :limit => 10
    t.string   "description",              :limit => 250
    t.decimal  "amount",                                  :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                                             :null => false
    t.datetime "updated_at",                                                             :null => false
    t.decimal  "balance",                                 :precision => 12, :scale => 3
    t.string   "ledger_entry_entity_type"
  end

  add_index "ledger_entries", ["ledger_entry_entity_id", "entry_type"], :name => "index_ledger_entries_on_payment_id_and_entry_type"
  add_index "ledger_entries", ["ledger_id"], :name => "index_ledger_entries_on_ledger_id"

  create_table "ledgers", :force => true do |t|
    t.integer  "ledgerable_id"
    t.string   "ledgerable_type"
    t.string   "ledger_type",     :limit => 20
    t.string   "ledger_name",     :limit => 50
    t.decimal  "min_balance",                   :precision => 12, :scale => 3
    t.decimal  "max_balance",                   :precision => 12, :scale => 3
    t.decimal  "current_balance",               :precision => 12, :scale => 3
    t.boolean  "active"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                                   :null => false
    t.datetime "updated_at",                                                   :null => false
    t.integer  "company_id"
  end

  add_index "ledgers", ["ledgerable_type", "ledgerable_id"], :name => "index_ledgers_on_ledgerable_type_and_ledgerable_id"

  create_table "location_size_codes", :force => true do |t|
    t.integer  "facility_id"
    t.string   "name",          :limit => 24
    t.string   "description",   :limit => 100
    t.decimal  "length",                       :precision => 12, :scale => 3
    t.decimal  "width",                        :precision => 12, :scale => 3
    t.decimal  "height",                       :precision => 12, :scale => 3
    t.string   "dimension_uom", :limit => 10
    t.decimal  "max_weight",                   :precision => 12, :scale => 3
    t.string   "weight_uom",    :limit => 10
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "location_size_codes", ["facility_id", "name"], :name => "index_location_size_codes_on_facility_id_and_name", :unique => true

  create_table "locations", :force => true do |t|
    t.integer  "facility_id"
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_shipping_dock",               :default => false
    t.string   "size_code",        :limit => 24
    t.string   "zone",             :limit => 64
  end

  create_table "lr_contents", :force => true do |t|
    t.integer  "lr_id"
    t.string   "product_name"
    t.decimal  "units",                                         :precision => 12, :scale => 3
    t.string   "uom",                             :limit => 20
    t.string   "length",                          :limit => 10
    t.string   "width",                           :limit => 10
    t.string   "height",                          :limit => 10
    t.decimal  "units_delivered",                               :precision => 12, :scale => 3
    t.decimal  "units_damaged",                                 :precision => 12, :scale => 3
    t.decimal  "units_short",                                   :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "unit_type",                       :limit => 20
    t.boolean  "is_delivered"
    t.integer  "request_id"
    t.integer  "product_id"
    t.string   "inventory_reference",                                                          :default => "", :null => false
    t.string   "delivery_order_number"
    t.decimal  "weight_input",                                  :precision => 12, :scale => 3
    t.string   "weight_measure"
    t.decimal  "volumetric_weight_input",                       :precision => 12, :scale => 3
    t.string   "volumetric_weight_input_measure"
  end

  add_index "lr_contents", ["lr_id"], :name => "index_lr_contents_on_lr_id"

  create_table "lr_pick_details", :force => true do |t|
    t.integer  "lr_content_id",                                                                    :null => false
    t.string   "location"
    t.string   "inventory_reference",                                              :default => "", :null => false
    t.decimal  "units",                             :precision => 12, :scale => 3
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "fifo_no",             :limit => 12
  end

  add_index "lr_pick_details", ["lr_content_id", "location", "inventory_reference"], :name => "unique_lr_pick_detail_index", :unique => true

  create_table "manifest_deps_packages", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "lr_id"
    t.boolean  "is_manifest_package"
    t.string   "package_label"
    t.string   "deps_type"
    t.datetime "created_at",          :null => false
    t.datetime "updated_at",          :null => false
  end

  create_table "manifest_lr_deps_images", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "lr_id"
    t.string   "deps_type"
    t.datetime "created_at",  :null => false
    t.datetime "updated_at",  :null => false
  end

  create_table "manifest_lrs", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "lr_id"
    t.string   "status",                          :limit => 15
    t.string   "loaded_at_location",              :limit => 50
    t.string   "unloaded_at_location",            :limit => 50
    t.integer  "loaded_at_facility_id"
    t.integer  "unloaded_at_facility_id"
    t.datetime "loaded_at"
    t.datetime "unloaded_at"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "pickup_stop_sequence"
    t.integer  "drop_stop_sequence"
    t.integer  "loaded_by_id"
    t.integer  "sub_manifest_id"
    t.decimal  "units_unloaded",                                :precision => 10, :scale => 0
    t.decimal  "units_damaged",                                 :precision => 10, :scale => 0
    t.decimal  "units_short",                                   :precision => 10, :scale => 0
    t.datetime "dispatched_at"
    t.boolean  "loaded_by_mobile",                                                             :default => false
    t.boolean  "unloaded_by_mobile",                                                           :default => false
    t.string   "purpose",                         :limit => 5
    t.boolean  "delivery_attempted",                                                           :default => false
    t.integer  "delivery_attempt_reason_code_id"
  end

  add_index "manifest_lrs", ["lr_id"], :name => "index_manifest_lrs_on_lr_id"
  add_index "manifest_lrs", ["manifest_id", "lr_id"], :name => "index_manifest_lrs_on_manifest_id_and_lr_id"
  add_index "manifest_lrs", ["sub_manifest_id"], :name => "index_manifest_lrs_on_sub_manifest_id"

  create_table "manifest_packages", :force => true do |t|
    t.string   "label"
    t.integer  "manifest_lr_id"
    t.datetime "loaded_at"
    t.integer  "loader_id"
    t.integer  "loading_facility_id"
    t.datetime "unloaded_at"
    t.integer  "unloader_id"
    t.integer  "unloading_facility_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "manifest_packages", ["manifest_lr_id"], :name => "index_manifest_packages_on_manifest_lr_id"

  create_table "manifest_stops", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "stop_sequence"
    t.string   "stop_type",                   :limit => 10
    t.string   "stop_area",                   :limit => 305
    t.string   "stop_company",                :limit => 305
    t.integer  "number_of_consignments"
    t.integer  "transport_order_id"
    t.float    "distance",                                                                  :default => 0.0
    t.float    "duration",                                                                  :default => 0.0
    t.integer  "facility_id"
    t.decimal  "lat",                                        :precision => 10, :scale => 8
    t.decimal  "lng",                                        :precision => 10, :scale => 8
    t.boolean  "is_predefined_stop",                                                        :default => false
    t.datetime "vehicle_reached_eta"
    t.datetime "vehicle_left_eta"
    t.datetime "vehicle_reached_actual_time"
    t.datetime "vehicle_left_actual_time"
    t.boolean  "is_skipped"
  end

  add_index "manifest_stops", ["manifest_id"], :name => "index_manifest_stops_on_manifest_id"

  create_table "manifests", :force => true do |t|
    t.string   "number",                         :limit => 25
    t.string   "vehicle_number",                 :limit => 15
    t.string   "string",                         :limit => 15
    t.integer  "origin_facility_id"
    t.integer  "final_destination_facility_id"
    t.integer  "service_provider_id"
    t.string   "status",                         :limit => 15
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_delivery_to_customer",                        :default => false
    t.integer  "truck_category_id"
    t.integer  "trip_distance"
    t.boolean  "demo_is_vhc_generated",                          :default => false
    t.integer  "destination_vendor_facility_id"
    t.integer  "destination_vendor_id"
    t.integer  "lane_id"
    t.datetime "manifest_date"
    t.integer  "service_option_id"
    t.integer  "delivery_user_id"
    t.integer  "trip_order_id"
    t.datetime "last_event_at"
    t.string   "last_event_type"
    t.string   "last_event_description"
    t.datetime "first_dispatch_date"
    t.integer  "from_challan_id"
    t.string   "reference_number"
    t.string   "notes"
    t.string   "procurement_type"
    t.string   "schedule_code"
    t.boolean  "is_confirmed",                                   :default => false
    t.boolean  "manually_resequenced",                           :default => false
    t.integer  "shipper_id"
    t.string   "trip_origin_city"
    t.string   "trip_destination_city"
    t.string   "trip_origin_state"
    t.string   "trip_destination_state"
    t.string   "billing_for"
    t.integer  "parent_trip_id"
    t.boolean  "is_scan_complete",                               :default => false
    t.boolean  "direct_pickup_from_customer"
    t.string   "device_tokens",                  :limit => 2048, :default => "--- []\n"
    t.string   "procurement_notes"
    t.string   "close_notes"
  end

  add_index "manifests", ["service_provider_id", "number"], :name => "index_manifests_on_service_provider_id_and_number"
  add_index "manifests", ["service_provider_id", "status", "lane_id"], :name => "idx_manifests_on_sp_status_lane_id"

  create_table "market_vehicle_auths", :force => true do |t|
    t.integer  "request_id"
    t.integer  "response_id"
    t.integer  "transporter_id"
    t.string   "status"
    t.string   "fleet_owner"
    t.decimal  "freight_charge",          :precision => 12, :scale => 3
    t.text     "reason_for_hire"
    t.string   "no_of_packages"
    t.decimal  "weight",                  :precision => 12, :scale => 3
    t.string   "weight_measure"
    t.decimal  "volume",                  :precision => 12, :scale => 3
    t.string   "volume_measure"
    t.text     "approved_notes"
    t.string   "approved_by"
    t.text     "rejected_notes"
    t.string   "rejected_by"
    t.datetime "canceled_date"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                             :null => false
    t.datetime "updated_at",                                             :null => false
    t.integer  "reject_reason_code_id"
    t.integer  "transit_hours"
    t.decimal  "advance_hire_percentage", :precision => 12, :scale => 3
    t.decimal  "advance_hire_amount",     :precision => 12, :scale => 3
  end

  add_index "market_vehicle_auths", ["request_id"], :name => "index_market_vehicle_auths_on_request_id"
  add_index "market_vehicle_auths", ["response_id"], :name => "index_market_vehicle_auths_on_response_id"
  add_index "market_vehicle_auths", ["transporter_id"], :name => "index_market_vehicle_auths_on_transporter_id"

  create_table "message_details", :force => true do |t|
    t.string   "subject"
    t.text     "body"
    t.string   "creation_type",    :limit => 10, :default => "USER"
    t.string   "messageable_type"
    t.integer  "messageable_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "sent_message_id"
    t.string   "message_type",     :limit => 30
    t.boolean  "is_task"
    t.string   "state",            :limit => 15
    t.integer  "state_updater_id"
    t.datetime "state_updated_at"
  end

  add_index "message_details", ["messageable_id", "messageable_type"], :name => "index_message_details_on_messageable_id_and_messageable_type"
  add_index "message_details", ["sent_message_id"], :name => "index_message_details_on_sent_message_id"

  create_table "message_types_privilege_groups", :force => true do |t|
    t.string   "message_types_list", :default => "--- []\n"
    t.integer  "privilege_group_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "message_types_privilege_groups", ["privilege_group_id"], :name => "index_message_types_privilege_groups_on_privilege_group_id"

  create_table "notifiable_events_privilege_groups", :force => true do |t|
    t.integer  "privilege_group_id"
    t.integer  "notification_master_record_id"
    t.datetime "created_at",                    :null => false
    t.datetime "updated_at",                    :null => false
  end

  create_table "notification_master_records", :force => true do |t|
    t.string   "name",            :limit => 100
    t.integer  "sequence_number"
    t.string   "category",        :limit => 50
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "notification_master_records", ["id"], :name => "index_notification_master_records_on_id"

  create_table "numeric_ranges", :force => true do |t|
    t.string   "range_type",          :limit => 15
    t.integer  "company_id"
    t.integer  "facility_id"
    t.string   "range_prefix_1",      :limit => 15
    t.string   "range_suffix_1",      :limit => 15
    t.decimal  "range_1_start",                     :precision => 20, :scale => 0
    t.decimal  "range_1_end",                       :precision => 20, :scale => 0
    t.decimal  "range_1_current",                   :precision => 20, :scale => 0
    t.decimal  "range_2_start",                     :precision => 20, :scale => 0
    t.decimal  "range_2_end",                       :precision => 20, :scale => 0
    t.decimal  "range_2_current",                   :precision => 20, :scale => 0
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "lock_version",                                                     :default => 0
    t.boolean  "auto_generate",                                                    :default => true
    t.integer  "provided_service_id"
    t.string   "range_prefix_2",      :limit => 15
    t.string   "range_suffix_2",      :limit => 15
    t.string   "check_digit_algo",    :limit => 50
    t.integer  "priority",                                                         :default => 10
    t.boolean  "is_disabled",                                                      :default => false
    t.integer  "customer_id"
    t.string   "reference"
    t.string   "consignment_type"
  end

  add_index "numeric_ranges", ["company_id", "range_type"], :name => "index_numeric_ranges_on_company_id_and_range_type"

  create_table "operational_reasons", :force => true do |t|
    t.integer  "event_id"
    t.string   "operationable_type"
    t.integer  "operationable_id"
    t.integer  "reason_code_id"
    t.string   "reason_code"
    t.datetime "occurred_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",         :null => false
    t.datetime "updated_at",         :null => false
  end

  add_index "operational_reasons", ["event_id"], :name => "index_operational_reasons_on_event_id"
  add_index "operational_reasons", ["operationable_id"], :name => "index_operational_reasons_on_operationable_id"

  create_table "operator_logout_details", :force => true do |t|
    t.integer  "operator_id"
    t.integer  "group_id"
    t.integer  "shift_id"
    t.datetime "logout_time"
    t.integer  "pending_task_count"
    t.datetime "created_at",         :null => false
    t.datetime "updated_at",         :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "closed_task_count"
  end

  add_index "operator_logout_details", ["operator_id", "group_id"], :name => "index_operator_logout_details_on_operator_id_and_group_id"

  create_table "otps", :force => true do |t|
    t.string   "mobile_number"
    t.string   "otpable_type"
    t.integer  "otpable_id"
    t.string   "remote_ip_address"
    t.string   "otp"
    t.datetime "otp_expiry_at"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "tag"
  end

  create_table "package_items", :force => true do |t|
    t.integer  "lr_id"
    t.integer  "lr_content_id"
    t.integer  "product_id"
    t.string   "label"
    t.integer  "shipper_id"
    t.integer  "service_provider_id"
    t.integer  "provider_id"
    t.boolean  "is_system_recorded",   :default => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                              :null => false
    t.datetime "updated_at",                              :null => false
    t.boolean  "is_delivered",         :default => false
    t.boolean  "is_damaged",           :default => false
    t.string   "master_package_label"
  end

  add_index "package_items", ["label"], :name => "index_package_items_on_label"
  add_index "package_items", ["lr_id", "lr_content_id"], :name => "index_package_items_on_lr_id_and_lr_content_id"
  add_index "package_items", ["master_package_label"], :name => "index_package_items_on_master_package_label"

  create_table "password_histories", :force => true do |t|
    t.integer  "user_id"
    t.string   "crypted_password", :limit => 40
    t.string   "salt",             :limit => 40
    t.datetime "created_at",                     :null => false
    t.datetime "updated_at",                     :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  add_index "password_histories", ["user_id"], :name => "index_password_histories_on_user_id"

  create_table "payment_accounts", :force => true do |t|
    t.string   "account_name",                 :limit => 50
    t.string   "account_number",               :limit => 50
    t.string   "account_provider_name",        :limit => 50
    t.string   "account_provider_identifier",  :limit => 50
    t.string   "account_provider_description", :limit => 100
    t.string   "payment_account_type",         :limit => 20
    t.string   "phone_no",                     :limit => 20
    t.integer  "payment_account_entity_id",                   :null => false
    t.string   "payment_account_entity_type",                 :null => false
    t.boolean  "active"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                  :null => false
    t.datetime "updated_at",                                  :null => false
    t.boolean  "can_pay_from"
    t.boolean  "can_receive_into"
  end

  add_index "payment_accounts", ["payment_account_entity_type", "payment_account_entity_id"], :name => "idx_payment_accounts_on_entity"

  create_table "payment_tid_facility_relationships", :force => true do |t|
    t.integer  "payment_tid_id"
    t.integer  "facility_id"
    t.datetime "created_at",     :null => false
    t.datetime "updated_at",     :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  add_index "payment_tid_facility_relationships", ["payment_tid_id", "facility_id"], :name => "idx_payement_tid_tid_facility"

  create_table "payment_tids", :force => true do |t|
    t.string   "name",               :limit => 50
    t.integer  "company_id"
    t.boolean  "is_active"
    t.boolean  "is_default"
    t.text     "config"
    t.string   "impl_class",         :limit => 50
    t.datetime "created_at",                       :null => false
    t.datetime "updated_at",                       :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "payment_account_id"
  end

  add_index "payment_tids", ["company_id", "is_active"], :name => "idx_tids_company_id_active"

  create_table "payments", :force => true do |t|
    t.string   "payment_entity_type",      :limit => 40
    t.integer  "payment_entity_id"
    t.decimal  "amount",                                 :precision => 12, :scale => 3
    t.integer  "sequence_number"
    t.string   "notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "payor_id"
    t.integer  "payee_id"
    t.datetime "payment_date"
    t.string   "payment_type",             :limit => 20
    t.string   "payment_mode"
    t.string   "ref1"
    t.string   "ref2"
    t.string   "ref3"
    t.string   "ref1_name"
    t.string   "ref2_name"
    t.string   "ref3_name"
    t.integer  "payee_payment_account_id"
    t.decimal  "tds_percentage",                         :precision => 12, :scale => 3
    t.decimal  "tds_amount",                             :precision => 12, :scale => 3
    t.string   "status",                   :limit => 20
    t.boolean  "payor_published",                                                       :default => false
    t.boolean  "active",                                                                :default => true
    t.string   "shipx_payment_reference",  :limit => 30
    t.boolean  "payee_published",                                                       :default => false
    t.integer  "payor_payment_account_id"
    t.integer  "ledger_id"
    t.string   "system_payment_mode"
    t.integer  "tds_percentage_cc_id"
    t.boolean  "is_completed"
  end

  add_index "payments", ["payee_id", "payment_date", "status"], :name => "index_payments_on_payee_id_and_payment_date_and_status"
  add_index "payments", ["payment_entity_type", "payment_entity_id"], :name => "index_payments_on_payment_entity_type_and_payment_entity_id"
  add_index "payments", ["payor_id", "payment_date", "status"], :name => "index_payments_on_payor_id_and_payment_date_and_status"
  add_index "payments", ["shipx_payment_reference"], :name => "index_payments_on_shipx_payment_reference", :unique => true

  create_table "performance_ratings", :force => true do |t|
    t.integer  "company_relationship_id"
    t.string   "parameter",               :limit => 50
    t.integer  "requested_count"
    t.integer  "fulfilled_count"
    t.datetime "start_date"
    t.datetime "end_date"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "performance_ratings", ["company_relationship_id"], :name => "index_performance_ratings_on_company_relationship_id"

  create_table "pg_payments", :force => true do |t|
    t.integer  "payment_id"
    t.integer  "payment_tid_id"
    t.string   "pg_uniq_id",                  :limit => 50
    t.text     "initiate_payment_response"
    t.text     "callback_message"
    t.text     "latest_status_response"
    t.string   "pg_status",                   :limit => 50
    t.string   "payee_name"
    t.string   "payee_email_id"
    t.string   "payee_phone_no"
    t.string   "payment_url"
    t.text     "qr_code"
    t.datetime "created_at",                                :null => false
    t.datetime "updated_at",                                :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.boolean  "cancel_confirmation_awaited"
    t.text     "cancel_payment_response"
    t.datetime "cancel_initiated_date"
  end

  add_index "pg_payments", ["payment_id"], :name => "idx_pg_payments_payment_id"
  add_index "pg_payments", ["payment_tid_id", "pg_uniq_id"], :name => "idx_pg_payments_tid_id_pg_uniq_id"

  create_table "phone_geolocations", :force => true do |t|
    t.string   "phone_number",                :limit => 20
    t.datetime "logged_at"
    t.decimal  "lat",                                        :precision => 10, :scale => 7
    t.decimal  "lng",                                        :precision => 10, :scale => 7
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "gps_device_id"
    t.string   "event_type",                  :limit => 50
    t.string   "event_location",              :limit => 256
    t.string   "gps_device_identifier",       :limit => 256
    t.string   "shipment_identifier",         :limit => 256
    t.string   "eventable_type",              :limit => 64
    t.integer  "eventable_id"
    t.string   "vehicle_number",              :limit => 16
    t.integer  "vehicle_service_provider_id"
    t.integer  "event_location_facility_id"
    t.boolean  "event_recorded",                                                            :default => false
    t.float    "temperature"
    t.string   "reported_by"
    t.string   "recorded_by"
  end

  create_table "pickup_calendars", :force => true do |t|
    t.integer  "facility_id"
    t.integer  "provided_service_option_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "pickup_calendar_id"
    t.integer  "delivery_calendar_id"
  end

  add_index "pickup_calendars", ["facility_id", "provided_service_option_id"], :name => "idx_pickup_calendars_on_facility_pso"

  create_table "pin_codes", :force => true do |t|
    t.string   "code"
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "taluk",        :limit => 50
    t.string   "district",     :limit => 50
    t.string   "state",        :limit => 50
    t.string   "city",         :limit => 50
    t.string   "country_code", :limit => 2
  end

  add_index "pin_codes", ["code", "name"], :name => "index_pin_codes_on_code_and_name"
  add_index "pin_codes", ["code"], :name => "index_pin_codes_on_code"
  add_index "pin_codes", ["name"], :name => "index_pin_codes_on_name"
  add_index "pin_codes", ["state"], :name => "index_pin_codes_on_state"

  create_table "planned_stops", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "sequence"
    t.integer  "facility_id"
    t.integer  "service_provider_facility_id"
    t.boolean  "visible",                                                     :default => true
    t.integer  "stop_sequence_id"
    t.boolean  "dispatch_pending",                                            :default => false
    t.boolean  "unload_pending",                                              :default => false
    t.datetime "exp_arrival_time"
    t.datetime "act_arrival_time"
    t.datetime "exp_departure_time"
    t.datetime "act_departure_time"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.datetime "unloaded_at"
    t.datetime "dispatch_at"
    t.decimal  "weight_utilized",              :precision => 12, :scale => 3
    t.decimal  "volume_utilized",              :precision => 12, :scale => 3
    t.decimal  "chargable_weight_utilized",    :precision => 12, :scale => 3
    t.datetime "act_dock_time"
    t.datetime "exp_dock_time"
    t.datetime "curr_arrival_time"
    t.datetime "curr_dock_time"
    t.datetime "curr_departure_time"
    t.string   "dock_number"
    t.decimal  "d_weight",                     :precision => 12, :scale => 3
    t.decimal  "d_volume",                     :precision => 12, :scale => 3
    t.decimal  "d_chargeable_weight",          :precision => 12, :scale => 3
    t.integer  "arrival_delay_reason_id"
    t.integer  "dock_delay_reason_id"
    t.integer  "departure_delay_reason_id"
    t.string   "arrival_delay_reason_text"
    t.string   "dock_delay_reason_text"
    t.string   "departure_delay_reason_text"
    t.boolean  "manually_added_stop",                                         :default => false
    t.boolean  "is_skipped"
    t.datetime "act_gate_in_time"
    t.datetime "act_gate_out_time"
    t.datetime "act_dock_out_time"
    t.integer  "hamali_vendor_id"
    t.string   "unload_notes"
  end

  add_index "planned_stops", ["manifest_id"], :name => "index_planned_stops_on_manifest_id"

  create_table "pods", :force => true do |t|
    t.integer  "lr_id"
    t.boolean  "clean_pod"
    t.string   "status"
    t.integer  "expected_branch_id"
    t.integer  "pod_branch_id"
    t.integer  "customer_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                  :null => false
    t.datetime "updated_at",                  :null => false
    t.text     "pod_notes"
    t.datetime "received_at_branch_date"
    t.datetime "dispatched_date"
    t.datetime "received_by_commercial_date"
    t.datetime "closed_date"
    t.integer  "current_branch_id"
  end

  create_table "privilege_groups", :force => true do |t|
    t.integer  "company_id"
    t.string   "name"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "privilege_groups", ["company_id"], :name => "index_privilege_groups_on_company_id"

  create_table "products", :force => true do |t|
    t.integer "shipper_id"
    t.string  "name"
    t.string  "uom"
    t.string  "length"
    t.string  "width"
    t.string  "height"
    t.string  "unit_type"
    t.decimal "unit_weight",                           :precision => 12, :scale => 3
    t.string  "unit_weight_measure",    :limit => 10
    t.text    "notes"
    t.integer "product_category_id"
    t.string  "description"
    t.string  "display_name",           :limit => 510
    t.boolean "active",                                                               :default => true,  :null => false
    t.integer "allowable_excursion_id"
    t.integer "storage_category_id"
    t.string  "fifo_period",            :limit => 64
    t.integer "master_pack_quantity"
    t.boolean "uom_can_be_overridden",                                                :default => false
    t.boolean "is_default"
    t.decimal "weight_per_cft",                        :precision => 12, :scale => 3
  end

  add_index "products", ["shipper_id", "name"], :name => "index_products_on_shipper_id_and_name", :unique => true
  add_index "products", ["shipper_id"], :name => "index_products_on_shipper_id"

  create_table "proposal_request_headers", :force => true do |t|
    t.integer  "requester_id"
    t.datetime "starts_at"
    t.datetime "ends_at"
    t.datetime "due_at"
    t.string   "reference"
    t.text     "notes"
    t.boolean  "review_before_sending",                   :default => false
    t.boolean  "closed",                                  :default => false
    t.integer  "service_option_id"
    t.string   "direction",                 :limit => 10, :default => "outbound"
    t.string   "additional_contact_name"
    t.string   "additional_email"
    t.string   "additional_mobile",         :limit => 20
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "show_lowest_quote",                       :default => false
    t.text     "special_instructions"
    t.boolean  "autogenerate_transporters",               :default => true
  end

  create_table "provided_service_options", :force => true do |t|
    t.integer  "provided_service_id"
    t.integer  "service_option_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "custom_name"
    t.integer  "rateable_provided_service_option_id"
    t.integer  "transit_provided_service_option_id"
    t.boolean  "is_self_pickup",                          :default => false
    t.boolean  "challan_billing_for_outsourced_delivery"
    t.boolean  "is_disabled",                             :default => false
    t.boolean  "physical_pod_required",                   :default => false
    t.boolean  "ptl_tracking_required",                   :default => false
  end

  add_index "provided_service_options", ["provided_service_id"], :name => "index_provided_service_options_on_provided_service_id"

  create_table "provided_services", :force => true do |t|
    t.integer  "service_provider_id"
    t.integer  "service_id"
    t.decimal  "min_units",                                  :precision => 12, :scale => 3
    t.decimal  "max_units",                                  :precision => 12, :scale => 3
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "uom",                          :limit => 20
    t.boolean  "outsourced",                                                                :default => false
    t.boolean  "service_tax_exempt",                                                        :default => false
    t.boolean  "provided_to_customer"
    t.boolean  "provided_by_vendor"
    t.boolean  "billed_to_customer"
    t.boolean  "billed_by_vendor"
    t.string   "label_for_ref_1",              :limit => 50
    t.string   "label_for_ref_2",              :limit => 50
    t.string   "label_for_ref_3",              :limit => 50
    t.string   "label_for_ref_4",              :limit => 50
    t.string   "label_for_ref_5",              :limit => 50
    t.boolean  "applicable_date_mandatory"
    t.boolean  "auto_recompute_eta",                                                        :default => false
    t.integer  "default_tds_percentage_id"
    t.string   "service_for",                  :limit => 10,                                :default => "Both"
    t.boolean  "complete_on_create"
    t.boolean  "is_inter_branch",                                                           :default => false
    t.boolean  "is_credit_debit_note_service",                                              :default => false
  end

  add_index "provided_services", ["service_provider_id"], :name => "index_provided_services_on_service_provider_id"

  create_table "provision_details", :force => true do |t|
    t.string   "type",                   :limit => 60
    t.string   "status",                 :limit => 30
    t.integer  "provision_period_id"
    t.integer  "contract_id"
    t.integer  "linked_detail_id"
    t.integer  "transport_order_id"
    t.string   "transport_order_number", :limit => 60
    t.text     "charges"
    t.datetime "transaction_date"
    t.datetime "provision_date"
    t.string   "ref1"
    t.string   "ref2"
    t.string   "ref3"
    t.string   "ref4"
    t.string   "ref5"
    t.string   "ref6"
    t.datetime "created_at",                                                                            :null => false
    t.datetime "updated_at",                                                                            :null => false
    t.integer  "facility_id"
    t.integer  "internal_order_id"
    t.boolean  "is_active",                                                           :default => true
    t.string   "ref7"
    t.string   "ref8"
    t.string   "ref9"
    t.text     "line_items"
    t.integer  "internal_order_number"
    t.decimal  "total_charges",                        :precision => 12, :scale => 3
  end

  add_index "provision_details", ["contract_id"], :name => "index_provision_details_on_contract_id"
  add_index "provision_details", ["facility_id"], :name => "index_provision_details_on_facility_id"
  add_index "provision_details", ["provision_period_id"], :name => "index_provision_details_on_provision_period_id"
  add_index "provision_details", ["transport_order_id"], :name => "index_provision_details_on_transport_order_id"
  add_index "provision_details", ["type", "status"], :name => "index_provision_details_on_type_and_status"

  create_table "provision_headers", :force => true do |t|
    t.string   "type",                :limit => 60
    t.integer  "provision_period_id"
    t.string   "status",              :limit => 60
    t.datetime "submitted_at"
    t.integer  "submitted_by"
    t.datetime "created_at",                        :null => false
    t.datetime "updated_at",                        :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "provision_date"
    t.datetime "doc_date"
    t.string   "doc_type",            :limit => 40
    t.string   "ref1"
    t.string   "ref2"
    t.string   "ref3"
  end

  add_index "provision_headers", ["status"], :name => "index_provision_headers_on_status"
  add_index "provision_headers", ["type", "provision_period_id"], :name => "index_provision_headers_on_type_and_provision_period_id"

  create_table "provision_periods", :force => true do |t|
    t.datetime "start_date"
    t.datetime "end_date"
    t.integer  "company_id"
    t.boolean  "active",                                                     :default => true
    t.string   "status",        :limit => 60
    t.datetime "created_at",                                                                   :null => false
    t.datetime "updated_at",                                                                   :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.decimal  "total_revenue",               :precision => 12, :scale => 3
    t.decimal  "total_cost",                  :precision => 12, :scale => 3
    t.string   "ref1"
    t.string   "ref2"
  end

  add_index "provision_periods", ["start_date", "end_date", "company_id"], :name => "company_and_periods"

  create_table "pulse_configs", :force => true do |t|
    t.string   "name"
    t.integer  "company_id"
    t.integer  "metabase_id"
    t.string   "locked_parameters"
    t.string   "unlocked_parameters"
    t.string   "pulse_type"
    t.text     "base_criteria_json"
    t.boolean  "is_active",           :default => true
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                            :null => false
    t.datetime "updated_at",                            :null => false
  end

  create_table "putaway_preferences", :force => true do |t|
    t.integer  "facility_id"
    t.integer  "storage_category_id"
    t.integer  "priority"
    t.string   "zone",                :limit => 64
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                        :null => false
    t.datetime "updated_at",                        :null => false
  end

  create_table "rating_rules", :force => true do |t|
    t.integer  "lane_service_id"
    t.integer  "contract_id"
    t.decimal  "min_charges",                                           :precision => 12, :scale => 3
    t.decimal  "fixed_charges_per_unit",                                :precision => 12, :scale => 3
    t.decimal  "forward_transportation_charges_per_unit",               :precision => 12, :scale => 3
    t.string   "unit"
    t.text     "rating_rule_logic"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_for_full_load",                                                                     :default => false
    t.integer  "serviced_truck_category_id"
    t.decimal  "lower_unit_limit",                                      :precision => 12, :scale => 3
    t.decimal  "higher_unit_limit",                                     :precision => 12, :scale => 3
    t.decimal  "detention_charges",                                     :precision => 12, :scale => 3
    t.integer  "number_of_free_detention_days"
    t.integer  "facility_category_id"
    t.string   "charge_type",                             :limit => 30
    t.integer  "response_id"
    t.integer  "product_category_id"
    t.date     "start_date"
    t.date     "end_date"
    t.boolean  "revised",                                                                              :default => false
    t.decimal  "fixed_charges",                                         :precision => 12, :scale => 3
    t.integer  "facility_id"
    t.boolean  "is_review_required"
    t.decimal  "minimum_units",                                         :precision => 12, :scale => 3
    t.integer  "service_item_id"
    t.string   "rating_category"
    t.boolean  "is_lane_match_external"
    t.boolean  "is_rateable_units_external"
    t.decimal  "free_units",                                            :precision => 12, :scale => 3
    t.decimal  "max_charges",                                           :precision => 12, :scale => 3
    t.string   "range_uom"
  end

  add_index "rating_rules", ["charge_type"], :name => "index_rating_rules_on_charge_type"
  add_index "rating_rules", ["contract_id"], :name => "index_rating_rules_on_contract_id"
  add_index "rating_rules", ["lane_service_id"], :name => "index_rating_rules_on_lane_service_id"

  create_table "ratings", :force => true do |t|
    t.integer  "service_provider_id"
    t.string   "origin"
    t.string   "destination"
    t.integer  "star"
    t.boolean  "supports_online_tracking", :default => true
    t.boolean  "supports_pickup",          :default => true
    t.boolean  "supports_delivery",        :default => true
    t.integer  "free_insurance_limit"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "ratings", ["service_provider_id"], :name => "index_ratings_on_service_provider_id"

  create_table "received_messages", :force => true do |t|
    t.integer  "message_detail_id"
    t.string   "state",             :limit => 10, :default => "created"
    t.integer  "recipient_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "yanker_id"
    t.datetime "sms_sent_at"
  end

  add_index "received_messages", ["message_detail_id"], :name => "index_received_messages_on_message_detail_id"
  add_index "received_messages", ["recipient_id", "state"], :name => "index_received_messages_on_recipient_id_and_state"

  create_table "reconcile_details", :force => true do |t|
    t.integer  "reconcile_id"
    t.integer  "reconcilable_id"
    t.string   "reconcilable_number"
    t.string   "reconcilable_type",       :limit => 25
    t.string   "state",                   :limit => 30
    t.boolean  "is_closed",                                                            :default => true
    t.boolean  "add_on",                                                               :default => false
    t.boolean  "is_resolved",                                                          :default => false
    t.decimal  "total_charge",                          :precision => 12, :scale => 3
    t.decimal  "weight",                                :precision => 12, :scale => 3
    t.decimal  "billable_weight",                       :precision => 12, :scale => 3
    t.string   "weight_measure",          :limit => 15
    t.string   "billable_weight_measure", :limit => 25
    t.string   "invoice_number",          :limit => 35
    t.string   "vehicle_number",          :limit => 15
    t.string   "vehicle_type"
    t.string   "product_category"
    t.integer  "truck_category_id"
    t.integer  "no_of_units"
    t.text     "charge_attrs"
    t.string   "reconcilable_ref1"
    t.string   "reconcilable_ref2"
    t.string   "reconcilable_ref3"
    t.string   "charge_ref1"
    t.string   "charge_ref2"
    t.string   "charge_ref3"
    t.string   "reason"
    t.string   "remark"
    t.string   "notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.datetime "invoice_date"
    t.boolean  "can_recompute"
    t.string   "reconcile_reason_code"
    t.decimal  "volume",                                :precision => 12, :scale => 3
    t.string   "volume_measure",          :limit => 15
    t.datetime "start_time"
    t.string   "user_assigned"
    t.string   "reference_number"
  end

  create_table "reconciliations", :force => true do |t|
    t.integer  "file_upload_id"
    t.integer  "customer_id"
    t.integer  "vendor_id"
    t.string   "status",            :limit => 15
    t.string   "invoice_type",      :limit => 15
    t.string   "reference_number",  :limit => 50
    t.string   "date_type",         :limit => 50
    t.datetime "start_date"
    t.datetime "end_date"
    t.integer  "uploaded_row_size"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "notes"
    t.string   "reason"
  end

  create_table "region_details", :force => true do |t|
    t.integer  "region_id"
    t.string   "pincode"
    t.string   "city"
    t.string   "state"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "reference"
  end

  create_table "regions", :force => true do |t|
    t.string   "name"
    t.integer  "company_id"
    t.string   "region_type"
    t.string   "state"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "region_sub_type"
  end

  create_table "reprocessable_api_requests", :force => true do |t|
    t.string   "controller_class",       :limit => 50
    t.string   "action_name",            :limit => 50
    t.text     "original_request",       :limit => 16777215
    t.text     "last_request",           :limit => 16777215
    t.text     "last_params",            :limit => 16777215
    t.text     "original_response",      :limit => 16777215
    t.text     "last_response",          :limit => 16777215
    t.string   "last_response_code",     :limit => 20
    t.string   "state",                  :limit => 20
    t.integer  "user_id"
    t.integer  "company_id"
    t.integer  "reprocessed_by_user_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                                 :null => false
    t.datetime "updated_at",                                 :null => false
  end

  create_table "requests", :force => true do |t|
    t.integer  "requester_id"
    t.integer  "origin_facility_id"
    t.integer  "destination_facility_id"
    t.boolean  "is_pickup_from_door"
    t.boolean  "is_drop_to_door"
    t.datetime "pickup_requested_at"
    t.datetime "delivery_requested_at"
    t.string   "status"
    t.string   "mode"
    t.datetime "expires_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "weight_measure",                      :limit => 10
    t.decimal  "volumetric_weight",                                  :precision => 12, :scale => 3
    t.decimal  "weight",                                             :precision => 12, :scale => 3
    t.string   "pickup_area"
    t.string   "delivery_area"
    t.string   "payment_mode"
    t.string   "additional_notes"
    t.string   "additional_email"
    t.integer  "consignment_value"
    t.string   "additional_mobile",                   :limit => 20
    t.boolean  "is_booked",                                                                         :default => false
    t.string   "consignee_company_name"
    t.string   "origin_input"
    t.string   "destination_input"
    t.integer  "consignor_user_id"
    t.integer  "consignee_user_id"
    t.string   "consignor_company_name"
    t.integer  "creator_shipper_facility_id"
    t.boolean  "is_full_load",                                                                      :default => false
    t.integer  "number_of_trucks_required"
    t.datetime "ready_for_pickup_at"
    t.integer  "reason_for_closing"
    t.string   "reason_for_closing_additional_text"
    t.boolean  "new_response_entered_flag",                                                         :default => false,                 :null => false
    t.integer  "truck_type_id"
    t.integer  "truck_size_id"
    t.integer  "truck_category_id"
    t.integer  "distance"
    t.integer  "o_city_id"
    t.integer  "d_city_id"
    t.integer  "origin_coordinate_id"
    t.integer  "destination_coordinate_id"
    t.integer  "consignor_company_id"
    t.integer  "consignee_company_id"
    t.string   "type",                                :limit => 20
    t.integer  "requestable_id"
    t.string   "requestable_type",                    :limit => 25
    t.string   "invoice_number",                      :limit => 256
    t.string   "additional_contact_name",             :limit => 30
    t.integer  "parent_request_id"
    t.boolean  "is_consolidated_request",                                                           :default => false
    t.text     "instructions"
    t.text     "documentation_ids"
    t.integer  "origin_region_radius"
    t.integer  "destination_region_radius"
    t.date     "rfp_start_date"
    t.date     "rfp_end_date"
    t.date     "rfp_due_date"
    t.integer  "mediator_id"
    t.string   "enroute_location_type",               :limit => 30,                                 :default => "no_enroute_location"
    t.string   "number_of_pieces",                    :limit => 20
    t.integer  "consignment_contents_count",                                                        :default => 0
    t.integer  "service_option_id"
    t.integer  "vehicle_availability_id"
    t.boolean  "weight_updated_manually"
    t.string   "destination_country_code",            :limit => 2
    t.string   "origin_country_code",                 :limit => 2
    t.integer  "proposal_request_header_id"
    t.decimal  "target_price",                                       :precision => 12, :scale => 3, :default => 0.0
    t.boolean  "is_roundtrip",                                                                      :default => false
    t.string   "response_uom"
    t.string   "consignor_name",                      :limit => 100
    t.string   "consignor_email",                     :limit => 50
    t.string   "consignor_phone",                     :limit => 20
    t.string   "consignee_name",                      :limit => 100
    t.string   "consignee_email",                     :limit => 50
    t.string   "consignee_phone",                     :limit => 20
    t.decimal  "volume",                                             :precision => 12, :scale => 3
    t.string   "volume_measure",                      :limit => 10
    t.boolean  "is_service_provider_created_request",                                               :default => false
    t.string   "pickup_request_type"
    t.string   "system_request_type"
    t.string   "reason_for_closing_text"
    t.string   "number",                              :limit => 50
  end

  add_index "requests", ["invoice_number"], :name => "index_requests_on_invoice_number"
  add_index "requests", ["parent_request_id"], :name => "index_requests_on_parent_request_id"
  add_index "requests", ["requestable_id", "requestable_type"], :name => "index_requests_on_requestable_id_and_requestable_type"
  add_index "requests", ["status", "consignee_company_id"], :name => "index_requests_on_status_and_consignee_company_id"
  add_index "requests", ["status", "consignor_company_id"], :name => "index_requests_on_status_and_consignor_company_id"
  add_index "requests", ["status", "requester_id"], :name => "index_requests_on_status_and_requester_id"

  create_table "responses", :force => true do |t|
    t.integer  "request_id"
    t.integer  "service_provider_id"
    t.decimal  "total",                                                 :precision => 12, :scale => 3
    t.datetime "pickup_at"
    t.datetime "delivery_at"
    t.string   "status"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.text     "terms_and_conditions"
    t.text     "route_description"
    t.integer  "option_number"
    t.boolean  "is_booked",                                                                            :default => false
    t.string   "transit_time"
    t.string   "number_of_stops"
    t.string   "routing_information"
    t.integer  "serving_facility_id"
    t.integer  "shipx_commission"
    t.text     "additional_notes"
    t.boolean  "is_service_tax_included",                                                              :default => false
    t.string   "type_of_truck"
    t.string   "free_detention_time"
    t.string   "detention_charge",                       :limit => 100
    t.boolean  "is_transhipment_with_other_consignment",                                               :default => false
    t.boolean  "is_exclusive_of_hamali_charges",                                                       :default => true
    t.decimal  "fohv_percentage",                                       :precision => 12, :scale => 3
    t.datetime "expires_at"
    t.boolean  "is_full_load_response"
    t.integer  "number_of_trucks_suggested"
    t.string   "unit_for_rate_calculation",              :limit => 10
    t.integer  "delivery_facility_id"
    t.string   "type",                                   :limit => 30
    t.integer  "contract_id"
    t.integer  "rating_rule_id"
    t.integer  "mediator_id"
    t.integer  "refined_response_id"
    t.boolean  "is_response_for_self_request",                                                         :default => false
    t.integer  "provided_service_option_id"
    t.string   "reason_for_reject",                      :limit => 15
    t.string   "reason_for_reject_additional_text"
    t.decimal  "advance_hire_percentage",                               :precision => 12, :scale => 3
  end

  add_index "responses", ["mediator_id"], :name => "index_responses_on_mediator_id"
  add_index "responses", ["refined_response_id"], :name => "index_responses_on_refined_response_id"
  add_index "responses", ["request_id"], :name => "index_quote_service_provider_responses_on_quote_id"
  add_index "responses", ["status", "mediator_id"], :name => "index_responses_on_status_and_mediator_id"
  add_index "responses", ["status", "service_provider_id"], :name => "index_responses_on_status_and_service_provider_id"

  create_table "reusable_packages", :force => true do |t|
    t.string   "label"
    t.integer  "company_id"
    t.integer  "product_id"
    t.string   "company_role"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",   :null => false
    t.datetime "updated_at",   :null => false
  end

  add_index "reusable_packages", ["company_id"], :name => "index_reusable_packages_on_company_id"
  add_index "reusable_packages", ["product_id"], :name => "index_reusable_packages_on_product_id"

  create_table "revision_request_details", :force => true do |t|
    t.integer  "revision_request_header_id"
    t.string   "field_name"
    t.string   "field_id"
    t.string   "current_value"
    t.string   "requested_value"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "current_unit",               :limit => 25
    t.string   "requested_unit",             :limit => 25
    t.string   "notes"
    t.string   "current_unit_measure"
    t.string   "requested_unit_measure"
    t.integer  "requested_for_field_id"
  end

  create_table "revision_request_headers", :force => true do |t|
    t.integer  "entityable_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "entityable_type",    :limit => 25
    t.integer  "revision_type_id"
    t.boolean  "active",                           :default => true
    t.string   "approver_notes"
    t.string   "requester_notes"
    t.integer  "requested_for_id"
    t.string   "requested_for_type", :limit => 25
    t.string   "revision_type"
  end

  create_table "revision_task_types", :force => true do |t|
    t.integer  "revision_type_id"
    t.integer  "task_type_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_editable",      :default => false
    t.boolean  "is_default",       :default => false
  end

  create_table "roles", :force => true do |t|
    t.string   "title"
    t.integer  "user_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "roles", ["user_id"], :name => "index_roles_on_user_id"

  create_table "saved_report_statistics", :force => true do |t|
    t.integer  "saved_report_id"
    t.string   "periodicity"
    t.datetime "start_time"
    t.datetime "end_time"
    t.string   "time_taken"
    t.string   "status"
    t.string   "memory_usage"
    t.datetime "created_at",      :null => false
    t.datetime "updated_at",      :null => false
  end

  add_index "saved_report_statistics", ["saved_report_id"], :name => "index_saved_report_statistics_on_saved_report_id"

  create_table "saved_reports", :force => true do |t|
    t.string   "name",                  :limit => 40
    t.string   "referer",               :limit => 80
    t.string   "base_report_name",      :limit => 80
    t.text     "report_template"
    t.integer  "creator_company_id"
    t.boolean  "is_public"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "privilege_group_id"
    t.string   "periodicity",                           :default => "none"
    t.string   "send_to",               :limit => 2048, :default => "--- []\n"
    t.string   "privilege_group_list",                  :default => "--- []\n"
    t.string   "subscribed_users_list",                 :default => "--- []\n"
    t.integer  "priority",                              :default => 100
    t.string   "additional_emails",     :limit => 2048, :default => "--- []\n"
  end

  add_index "saved_reports", ["creator_company_id", "is_public"], :name => "index_saved_reports_on_creator_company_id_and_is_public"
  add_index "saved_reports", ["creator_id"], :name => "index_saved_reports_on_creator_id"

  create_table "saved_searches", :force => true do |t|
    t.string   "name",               :limit => 40
    t.string   "query",              :limit => 150
    t.string   "model_name",         :limit => 25
    t.string   "engine_type",        :limit => 10
    t.integer  "creator_company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "referer",            :limit => 80
    t.integer  "privilege_group_id"
    t.integer  "facility_id"
    t.integer  "search_count"
    t.datetime "count_recorded_at"
  end

  add_index "saved_searches", ["facility_id", "privilege_group_id"], :name => "index_saved_searches_on_facility_id_and_privilege_group_id"

  create_table "scheduled_pulses", :force => true do |t|
    t.string   "name"
    t.integer  "pulse_config_id"
    t.string   "periodicity"
    t.string   "recepients"
    t.text     "saved_criteria_json"
    t.boolean  "is_active"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",            :null => false
    t.datetime "updated_at",            :null => false
    t.string   "additional_recepients"
    t.string   "customer_recepients"
    t.integer  "customer_id"
  end

  create_table "sent_messages", :force => true do |t|
    t.string   "state",              :limit => 10, :default => "created"
    t.integer  "sender_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.integer  "sender_facility_id"
  end

  add_index "sent_messages", ["sender_facility_id"], :name => "index_sent_messages_on_sender_facility_id"
  add_index "sent_messages", ["sender_id"], :name => "index_sent_messages_on_sender_id"

  create_table "service_categories", :force => true do |t|
    t.string "name",          :limit => 50
    t.string "category_type", :limit => 20
  end

  add_index "service_categories", ["name"], :name => "index_service_categories_on_name"

  create_table "service_items", :force => true do |t|
    t.string   "name",                :limit => 50
    t.string   "display_name",        :limit => 50
    t.string   "description"
    t.string   "unit_type",           :limit => 20
    t.integer  "company_id"
    t.boolean  "active"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                        :null => false
    t.datetime "updated_at",                        :null => false
    t.integer  "provided_service_id"
  end

  add_index "service_items", ["company_id"], :name => "index_service_items_on_company_id"

  create_table "service_options", :force => true do |t|
    t.integer  "service_id"
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "service_options", ["service_id"], :name => "index_service_options_on_service_id"

  create_table "service_products", :force => true do |t|
    t.integer  "product_id"
    t.string   "grouping_type"
    t.integer  "grouping_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "serviced_state_calendars", :force => true do |t|
    t.integer  "serviced_state_id"
    t.integer  "provided_service_option_id"
    t.integer  "pickup_calendar_id"
    t.integer  "delivery_calendar_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                 :null => false
    t.datetime "updated_at",                 :null => false
  end

  add_index "serviced_state_calendars", ["serviced_state_id", "provided_service_option_id"], :name => "idx_serviced_state_calendars_on_serviced_state_pso"

  create_table "serviced_states", :force => true do |t|
    t.integer "service_provider_id"
    t.integer "state_id"
    t.string  "service_type",        :limit => 20
  end

  add_index "serviced_states", ["service_provider_id"], :name => "index_serviced_states_on_service_provider_id"
  add_index "serviced_states", ["state_id"], :name => "index_serviced_states_on_state_id"

  create_table "serviced_truck_categories", :force => true do |t|
    t.integer  "service_provider_id"
    t.integer  "truck_category_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.float    "average_kms_per_day"
    t.integer  "seal_number_count",   :default => 0
  end

  add_index "serviced_truck_categories", ["service_provider_id"], :name => "index_serviced_truck_categories_on_service_provider_id"

  create_table "services", :force => true do |t|
    t.string   "name"
    t.boolean  "is_partial_load"
    t.decimal  "min_weight",                                  :precision => 12, :scale => 3
    t.decimal  "max_weight",                                  :precision => 12, :scale => 3
    t.boolean  "is_hub_and_spoke"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "service_category_id"
    t.date     "effective_start1"
    t.float    "applicable_service_tax_rate1",                                               :default => 0.0
    t.date     "effective_start2"
    t.float    "applicable_service_tax_rate2",                                               :default => 0.0
    t.string   "rate1_cess1_name",             :limit => 256
    t.float    "rate1_cess1_rate",                                                           :default => 0.0
    t.string   "rate1_cess2_name",             :limit => 256
    t.float    "rate1_cess2_rate",                                                           :default => 0.0
    t.string   "rate2_cess1_name",             :limit => 256
    t.float    "rate2_cess1_rate",                                                           :default => 0.0
    t.string   "rate2_cess2_name",             :limit => 256
    t.float    "rate2_cess2_rate",                                                           :default => 0.0
    t.string   "code"
    t.string   "description"
    t.float    "cgst_rate1",                                                                 :default => 0.0
    t.float    "sgst_rate1",                                                                 :default => 0.0
    t.float    "igst_rate1",                                                                 :default => 0.0
    t.float    "cgst_rate2",                                                                 :default => 0.0
    t.float    "sgst_rate2",                                                                 :default => 0.0
    t.float    "igst_rate2",                                                                 :default => 0.0
    t.string   "transportation_mode"
    t.boolean  "igst_applicable",                                                            :default => true
    t.boolean  "is_gta"
  end

  add_index "services", ["id"], :name => "index_services_on_id"

  create_table "sessions", :force => true do |t|
    t.string   "session_id", :null => false
    t.text     "data"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "sessions", ["session_id"], :name => "index_sessions_on_session_id"
  add_index "sessions", ["updated_at"], :name => "index_sessions_on_updated_at"

  create_table "shipx_customers", :force => true do |t|
    t.integer  "company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "shipx_customers", ["company_id"], :name => "index_shipx_customers_on_company_id"

  create_table "simple_captcha_data", :force => true do |t|
    t.string   "key",        :limit => 40
    t.string   "value",      :limit => 6
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "special_service_lines", :force => true do |t|
    t.integer  "special_service_id"
    t.integer  "requestable_id"
    t.string   "requestable_type"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "special_services", :force => true do |t|
    t.string   "name"
    t.integer  "service_id"
    t.string   "charge_type"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "sso_configs", :force => true do |t|
    t.string   "name",              :limit => 50
    t.string   "uid",               :limit => 20
    t.string   "idp_metadata_url",  :limit => 100
    t.text     "config_json"
    t.string   "custom_logout_url", :limit => 100
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                       :null => false
    t.datetime "updated_at",                       :null => false
  end

  add_index "sso_configs", ["uid"], :name => "index_sso_configs_on_uid"

  create_table "states", :force => true do |t|
    t.string  "name",               :limit => 50
    t.string  "country_code",       :limit => 2
    t.string  "code",               :limit => 5
    t.boolean "is_union_territory",               :default => false
  end

  add_index "states", ["id"], :name => "index_states_on_id"
  add_index "states", ["name"], :name => "index_states_on_name"

  create_table "static_routes", :force => true do |t|
    t.string   "name"
    t.integer  "lane_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "static_routes", ["lane_id"], :name => "index_static_routes_on_lane_id"

  create_table "stop_schedules", :force => true do |t|
    t.integer  "lane_id"
    t.string   "stop_type",      :limit => 16
    t.integer  "stop_id"
    t.string   "arrival_time",   :limit => 10
    t.string   "departure_time", :limit => 10
    t.integer  "departure_day",                :default => 1
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "docking_time"
    t.string   "tolerance_time"
    t.string   "schedule_code"
    t.integer  "arrival_day",                  :default => 1
    t.integer  "dock_day",                     :default => 1
  end

  add_index "stop_schedules", ["lane_id"], :name => "index_stop_schedules_on_lane_id"
  add_index "stop_schedules", ["stop_id"], :name => "index_stop_schedules_on_stop_id"

  create_table "stop_sequences", :force => true do |t|
    t.integer  "static_route_id"
    t.integer  "facility_id"
    t.integer  "position"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_pickup_point",  :default => true
    t.boolean  "is_drop_point",    :default => true
    t.boolean  "is_transit_point"
  end

  add_index "stop_sequences", ["static_route_id"], :name => "index_stop_sequences_on_static_route_id"

  create_table "sub_manifests", :force => true do |t|
    t.integer  "manifest_id"
    t.integer  "number"
    t.integer  "entry_facility_id"
    t.integer  "exit_facility_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.decimal  "weight_utilized",               :precision => 12, :scale => 3
    t.decimal  "volume_utilized",               :precision => 12, :scale => 3
    t.decimal  "chargable_weight_utilized",     :precision => 12, :scale => 3
    t.integer  "entry_planned_stop_id"
    t.integer  "exit_planned_stop_id"
    t.decimal  "loaded_wt",                     :precision => 12, :scale => 3
    t.decimal  "unloaded_wt",                   :precision => 12, :scale => 3
    t.decimal  "loaded_vol",                    :precision => 12, :scale => 3
    t.decimal  "unloaded_vol",                  :precision => 12, :scale => 3
    t.decimal  "loaded_ch_wt",                  :precision => 12, :scale => 3
    t.decimal  "unloaded_ch_wt",                :precision => 12, :scale => 3
    t.string   "consolidated_eway_bill_number"
    t.string   "consolidated_eway_bill_status"
    t.boolean  "marked_as_direct_delvery"
    t.integer  "original_exit_facility_id"
    t.boolean  "is_direct_pickup"
  end

  add_index "sub_manifests", ["manifest_id", "number"], :name => "index_sub_manifests_on_manifest_id_and_number", :unique => true

  create_table "subscribed_charges", :force => true do |t|
    t.integer  "subscribed_to_id"
    t.string   "subscribed_to_type"
    t.string   "charge_type"
    t.datetime "created_at",         :null => false
    t.datetime "updated_at",         :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
  end

  add_index "subscribed_charges", ["subscribed_to_id", "subscribed_to_type"], :name => "index_subscribed_charges_on_subscribed_to"

  create_table "subscribed_company_privileges", :force => true do |t|
    t.integer  "company_id"
    t.integer  "company_privilege_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "subscribed_company_privileges", ["company_id"], :name => "index_subscribed_company_privileges_on_company_id"

  create_table "subscribed_drivers", :force => true do |t|
    t.integer  "driver_id"
    t.integer  "company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "user_id"
    t.integer  "facility_id"
  end

  add_index "subscribed_drivers", ["facility_id"], :name => "index_subscribed_drivers_on_facility_id"

  create_table "subscribed_hold_type_privileges", :force => true do |t|
    t.integer  "hold_type_id"
    t.integer  "company_privilege_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "subscribed_privileges", :force => true do |t|
    t.integer  "privilege_group_id"
    t.integer  "privilege_id",                     :null => false
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "privilege_type",     :limit => 50, :null => false
  end

  add_index "subscribed_privileges", ["privilege_group_id"], :name => "index_subscribed_privileges_on_privilege_group_id"

  create_table "subscribed_service_categories", :force => true do |t|
    t.integer  "service_category_id"
    t.integer  "company_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "subscribed_service_categories", ["company_id"], :name => "index_subscribed_service_categories_on_company_id"

  create_table "subscribed_vehicles", :force => true do |t|
    t.integer  "company_id"
    t.integer  "vehicle_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "last_inspected_by"
    t.datetime "last_inspected_at"
    t.string   "last_inspected_status"
    t.string   "last_inspected_lat"
    t.string   "last_inspected_lng"
  end

  create_table "supplementary_service_order_lines", :force => true do |t|
    t.integer  "service_item_id"
    t.integer  "supplementary_service_order_id"
    t.decimal  "units",                                        :precision => 12, :scale => 3
    t.decimal  "units_completed",                              :precision => 12, :scale => 3
    t.string   "unit_type",                      :limit => 20
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "supplementary_service_order_lines", ["supplementary_service_order_id"], :name => "supplementary_so_lines_so_id"

  create_table "supplementary_service_orders", :force => true do |t|
    t.integer  "company_id"
    t.integer  "provided_service_option_id"
    t.integer  "service_provider_id"
    t.integer  "customer_id"
    t.integer  "facility_id"
    t.integer  "provided_for_id"
    t.string   "provided_for_type"
    t.integer  "executed_facility_id"
    t.string   "status",                                       :limit => 20
    t.datetime "applicable_start_date"
    t.datetime "applicable_end_date"
    t.datetime "billing_date"
    t.datetime "start_date"
    t.datetime "requested_completion_date"
    t.datetime "expected_completion_date"
    t.datetime "actual_completion_date"
    t.string   "customer_reference",                           :limit => 50
    t.string   "vendor_reference",                             :limit => 50
    t.string   "ref_1"
    t.string   "ref_2"
    t.string   "ref_3"
    t.string   "ref_4"
    t.string   "ref_5"
    t.integer  "vendor_supplementary_service_order_bill_id"
    t.integer  "customer_supplementary_service_order_bill_id"
    t.string   "number",                                       :limit => 50
    t.string   "cancelation_reason",                           :limit => 50
    t.string   "notes",                                        :limit => 200
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "customer_facility_id"
  end

  add_index "supplementary_service_orders", ["company_id", "facility_id"], :name => "index_supplementary_service_orders_on_company_id_and_facility_id"
  add_index "supplementary_service_orders", ["company_id", "number"], :name => "index_supplementary_service_orders_on_company_id_and_number"
  add_index "supplementary_service_orders", ["company_id"], :name => "index_supplementary_service_orders_on_company_id"
  add_index "supplementary_service_orders", ["customer_id", "customer_reference"], :name => "index_on_customer_id_and_customer_reference"
  add_index "supplementary_service_orders", ["number"], :name => "index_supplementary_service_orders_on_number"
  add_index "supplementary_service_orders", ["service_provider_id", "vendor_reference"], :name => "index_on_service_provider_id_and_vendor_reference"

  create_table "support_utils", :force => true do |t|
    t.datetime "created_at",            :null => false
    t.datetime "updated_at",            :null => false
    t.string   "document_file_name"
    t.string   "document_content_type"
    t.string   "document_file_size"
    t.string   "document_updated_at"
    t.string   "action"
    t.string   "status"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.string   "error_file_path"
  end

  create_table "tag_relationships", :force => true do |t|
    t.integer  "taggable_id"
    t.string   "taggable_type", :limit => 50
    t.integer  "tag_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                  :null => false
    t.datetime "updated_at",                  :null => false
    t.string   "purpose"
  end

  create_table "tags", :force => true do |t|
    t.integer  "shipx_customer_id"
    t.string   "tag"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",        :null => false
    t.datetime "updated_at",        :null => false
    t.string   "tag_unique"
  end

  add_index "tags", ["shipx_customer_id", "tag"], :name => "index_tags_on_shipx_customer_id_and_tag"

  create_table "targets", :force => true do |t|
    t.integer  "entity_id",                                                :null => false
    t.string   "entity_type", :limit => 64,                                :null => false
    t.integer  "year",                                                     :null => false
    t.integer  "month"
    t.decimal  "tonnage",                   :precision => 12, :scale => 3
    t.decimal  "revenue",                   :precision => 12, :scale => 3
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "task_assignments", :force => true do |t|
    t.integer  "user_id"
    t.integer  "task_type_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "task_rules", :force => true do |t|
    t.string   "event_type"
    t.string   "entity_type"
    t.integer  "sequence"
    t.integer  "condition_id"
    t.integer  "shipx_customer_id"
    t.integer  "task_type_id"
    t.string   "activity"
    t.string   "assigned_to_facility_type"
    t.integer  "auto_hold_type_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                :null => false
    t.datetime "updated_at",                :null => false
    t.integer  "facility_type_cotegory_id"
  end

  create_table "template_masters", :force => true do |t|
    t.string   "template_type", :limit => 50
    t.string   "template_name", :limit => 256
    t.string   "name",          :limit => 50
    t.string   "description",   :limit => 256
    t.string   "file_name",     :limit => 256
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                   :null => false
    t.datetime "updated_at",                   :null => false
  end

  add_index "template_masters", ["template_type", "template_name"], :name => "idx_template_masters_on_temptype_tempname"

  create_table "transport_order_cost_revenues", :force => true do |t|
    t.integer  "cost_contributer_id"
    t.integer  "cost_service_provider_id"
    t.decimal  "cost_percentage",             :precision => 12, :scale => 3
    t.integer  "shipper_id"
    t.integer  "revenue_contributer_id"
    t.integer  "revenue_service_provider_id"
    t.decimal  "revenue_percentage",          :precision => 12, :scale => 3
    t.boolean  "is_pickup"
    t.boolean  "is_line_haul"
    t.boolean  "is_delivery"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_feeder"
    t.boolean  "is_service"
  end

  create_table "transport_order_extensions", :force => true do |t|
    t.integer  "transport_order_id"
    t.integer  "gps_device_id"
    t.string   "current_location_string",              :limit => 256
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "compute_charges",                                                                    :default => true
    t.string   "last_event_type"
    t.string   "last_event_description"
    t.boolean  "consolidate",                                                                        :default => false
    t.boolean  "draft",                                                                              :default => false
    t.boolean  "multi_invoice",                                                                      :default => false
    t.boolean  "is_market_vehicle",                                                                  :default => false
    t.integer  "pickup_additional_kms"
    t.integer  "delivery_additional_kms"
    t.string   "delivered_through"
    t.string   "trip_notes"
    t.integer  "appointment_slot_id"
    t.date     "appointment_slot_date"
    t.integer  "pickup_attempt_reason_code_id"
    t.integer  "pickup_attempt_count"
    t.integer  "delivery_attempt_count"
    t.decimal  "gps_distance",                                        :precision => 12, :scale => 3
    t.boolean  "is_cod_payment_received",                                                            :default => false
    t.string   "cod_payment_mode"
    t.string   "cod_payment_reference"
    t.decimal  "google_computed_distance",                            :precision => 12, :scale => 3
    t.string   "reason_for_canceling_text"
    t.datetime "invoice_eligible_date"
    t.datetime "last_successful_reconciliation_date"
    t.string   "last_successful_reconciliation_state", :limit => 30
    t.string   "delivery_ref1"
    t.string   "delivery_ref1_type"
    t.string   "delivery_ref2"
    t.string   "delivery_ref2_type"
    t.decimal  "total_hours_ran",                                     :precision => 12, :scale => 3
    t.decimal  "over_time_in_hours",                                  :precision => 12, :scale => 3
    t.string   "gps_trip_id"
    t.decimal  "delivery_deviation_distance",                         :precision => 12, :scale => 3
    t.decimal  "pickup_deviation_distance",                           :precision => 12, :scale => 3
    t.string   "ops_reference"
    t.string   "gst_number"
    t.integer  "manage_by_facility_id"
    t.integer  "pickup_service_lane_id"
    t.integer  "delivery_service_lane_id"
    t.integer  "delivery_attempt_reason_code_id"
    t.string   "consignment_type"
    t.boolean  "volume_updated_manually"
    t.string   "pickedup_through"
    t.decimal  "pickup_distance",                                     :precision => 12, :scale => 3
    t.decimal  "delivery_distance",                                   :precision => 12, :scale => 3
    t.string   "consignor_lat_lng"
    t.string   "consignee_lat_lng"
    t.string   "vendor_pan_number"
    t.string   "delivery_verification_code",           :limit => 16
    t.string   "driver_mobile_number",                 :limit => 20
    t.string   "farthest_consignee_lat_lng"
    t.integer  "return_reason_code_id"
    t.integer  "return_facility_id"
    t.string   "risk_at",                              :limit => 25
  end

  create_table "transport_orders", :force => true do |t|
    t.string   "number",                               :limit => 50
    t.boolean  "is_full_load"
    t.text     "notes"
    t.integer  "response_id"
    t.integer  "service_provider_pickup_contact_id"
    t.integer  "service_provider_delivery_contact_id"
    t.integer  "vehicle_id"
    t.integer  "driver1_id"
    t.integer  "driver2_id"
    t.integer  "loading_supervisor_id"
    t.string   "pickup_reported_by",                   :limit => 100
    t.datetime "vehicle_arrived_at"
    t.datetime "loading_finished_at"
    t.text     "pickup_notes"
    t.string   "pickup_location",                      :limit => 100
    t.integer  "delivered_by_driver_id"
    t.integer  "delivered_by_vehicle_id"
    t.string   "delivered_at_location",                :limit => 100
    t.boolean  "is_damaged"
    t.boolean  "is_shortage"
    t.text     "delivery_notes"
    t.string   "delivered_to_contact_name",            :limit => 100
    t.string   "delivery_reported_by",                 :limit => 100
    t.datetime "delivered_at"
    t.datetime "vehicle_arrived_at_destination_at"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "request_id"
    t.string   "state",                                :limit => 20
    t.integer  "consignor_address_id"
    t.integer  "consignee_address_id"
    t.boolean  "is_pickup_from_door"
    t.boolean  "is_drop_to_door"
    t.decimal  "weight",                                                   :precision => 12, :scale => 3
    t.string   "weight_measure"
    t.string   "payment_mode"
    t.integer  "truck_category_id"
    t.integer  "serving_facility_at_origin_id"
    t.integer  "serving_facility_at_destination_id"
    t.decimal  "base_charge",                                              :precision => 12, :scale => 3
    t.decimal  "gc_or_lr_charge",                                          :precision => 12, :scale => 3
    t.decimal  "service_charge",                                           :precision => 12, :scale => 3
    t.decimal  "total_charge",                                             :precision => 12, :scale => 3
    t.integer  "service_provider_id"
    t.decimal  "distance",                                                 :precision => 12, :scale => 3
    t.integer  "consignor_company_id"
    t.string   "consignor_company_name",               :limit => 150
    t.string   "consignor_address_line1"
    t.string   "consignor_address_line2"
    t.string   "consignor_city",                       :limit => 50
    t.string   "consignor_state",                      :limit => 50
    t.string   "consignor_pin",                        :limit => 8
    t.string   "consignor_name",                       :limit => 100
    t.string   "consignor_email",                      :limit => 50
    t.string   "consignor_phone",                      :limit => 20
    t.integer  "consignee_company_id"
    t.string   "consignee_company_name",               :limit => 150
    t.string   "consignee_address_line1"
    t.string   "consignee_address_line2"
    t.string   "consignee_city",                       :limit => 50
    t.string   "consignee_state",                      :limit => 50
    t.string   "consignee_pin",                        :limit => 8
    t.string   "consignee_name",                       :limit => 100
    t.string   "consignee_email",                      :limit => 50
    t.string   "consignee_phone",                      :limit => 20
    t.integer  "shipper_id"
    t.string   "consignor_address_line3"
    t.string   "consignee_address_line3"
    t.boolean  "is_pickup_recorded"
    t.integer  "creator_shipper_facility_id"
    t.string   "service_name",                         :limit => 20
    t.integer  "provided_service_option_id"
    t.string   "invoice_number",                       :limit => 1000
    t.string   "type",                                 :limit => 20
    t.string   "fleet_owner",                          :limit => 50
    t.string   "fleet_owner_contact",                  :limit => 100
    t.integer  "number_of_stops"
    t.datetime "dispatch_date"
    t.datetime "due_date"
    t.integer  "reason_for_canceling"
    t.string   "reason_for_canceling_additional_text"
    t.datetime "ready_for_pickup_at"
    t.datetime "original_eta"
    t.integer  "service_id"
    t.decimal  "consignment_value",                                        :precision => 12, :scale => 3
    t.integer  "rating_rule_id"
    t.integer  "contract_id"
    t.boolean  "is_rate_copied_from_response"
    t.integer  "invoice_id"
    t.integer  "lane_id"
    t.integer  "current_location_facility_id"
    t.decimal  "volume",                                                   :precision => 12, :scale => 3
    t.decimal  "weight_per_cft",                                           :precision => 12, :scale => 3
    t.integer  "mediator_id"
    t.string   "number_of_pieces",                     :limit => 20
    t.integer  "lr_contents_count",                                                                       :default => 0
    t.boolean  "is_secondary",                                                                            :default => false
    t.datetime "current_eta"
    t.string   "tracking_hash",                        :limit => 21
    t.string   "seal_number",                          :limit => 20
    t.boolean  "seal_broken"
    t.integer  "parent_lr_id"
    t.string   "receiving_dock_location"
    t.string   "shipping_dock_location"
    t.integer  "from_challan_id"
    t.boolean  "weight_updated_manually"
    t.boolean  "pending_charge_updates"
    t.integer  "service_lane_id"
    t.integer  "last_known_transit_point_id"
    t.decimal  "advance_hire_percentage",                                  :precision => 12, :scale => 3
    t.string   "consignee_country_code",               :limit => 2
    t.string   "consigonor_country_code",              :limit => 2
    t.string   "ref1"
    t.string   "ref2"
    t.datetime "pickup_expected_at"
    t.integer  "reason_for_delay"
    t.string   "reason_for_delay_text"
    t.decimal  "volumetric_weight_input",                                  :precision => 12, :scale => 3
    t.string   "volumetric_weight_input_measure"
    t.integer  "attached_vehicle_id"
    t.decimal  "distance_ran",                                             :precision => 12, :scale => 3
    t.decimal  "odometer_start",                                           :precision => 12, :scale => 3
    t.decimal  "odometer_end",                                             :precision => 12, :scale => 3
    t.decimal  "extra_hours",                                              :precision => 12, :scale => 3
    t.integer  "outsourced_from_lr_id"
    t.integer  "print_count",                                                                             :default => 0
    t.integer  "package_print_count",                                                                     :default => 0
    t.integer  "reason_for_delay_code_id"
    t.datetime "last_event_at"
    t.integer  "attached_vehicle_order_id"
    t.string   "volume_measure",                       :limit => 10
    t.binary   "extn_attrs",                           :limit => 16777215
    t.boolean  "archive",                                                                                 :default => false
    t.string   "delivery_ref1"
    t.string   "delivery_ref2"
    t.string   "delivery_ref1_type"
    t.string   "delivery_ref2_type"
  end

  add_index "transport_orders", ["consignee_address_id"], :name => "index_transport_orders_on_consignee_address_id"
  add_index "transport_orders", ["consignor_address_id"], :name => "index_transport_orders_on_consignor_address_id"
  add_index "transport_orders", ["consignor_company_id"], :name => "index_transport_orders_on_consignor_company_id"
  add_index "transport_orders", ["invoice_id"], :name => "index_transport_orders_on_invoice_id"
  add_index "transport_orders", ["invoice_number"], :name => "index_transport_orders_on_invoice_number", :length => {"invoice_number"=>255}
  add_index "transport_orders", ["parent_lr_id"], :name => "index_transport_orders_on_parent_lr_id"
  add_index "transport_orders", ["request_id"], :name => "index_transport_orders_on_request_id"
  add_index "transport_orders", ["service_provider_id", "current_location_facility_id"], :name => "idx_transport_orders_on_sp_current_location"
  add_index "transport_orders", ["service_provider_id", "number"], :name => "index_transport_orders_on_service_provider_id_and_number"
  add_index "transport_orders", ["shipper_id", "number"], :name => "index_transport_orders_on_shipper_id_and_number"
  add_index "transport_orders", ["tracking_hash"], :name => "index_transport_orders_on_tracking_hash"
  add_index "transport_orders", ["vehicle_id"], :name => "index_transport_orders_on_vehicle_id"

  create_table "trip_schedules", :force => true do |t|
    t.integer  "origin_facility_id"
    t.integer  "destination_facility_id"
    t.string   "days_of_week",            :limit => 20
    t.integer  "number_of_deliveries"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "start_time",              :limit => 10
    t.string   "end_time",                :limit => 10
  end

  add_index "trip_schedules", ["destination_facility_id"], :name => "index_trip_schedules_on_destination_facility_id"
  add_index "trip_schedules", ["origin_facility_id"], :name => "index_trip_schedules_on_origin_facility_id"

  create_table "truck_categories", :force => true do |t|
    t.string   "name"
    t.integer  "truck_size_id"
    t.integer  "truck_type_id"
    t.decimal  "max_weight",           :precision => 12, :scale => 3
    t.decimal  "pct_weight_tolerance", :precision => 12, :scale => 3
    t.decimal  "max_volume",           :precision => 12, :scale => 3
    t.decimal  "pct_volume_tolerance", :precision => 12, :scale => 3
    t.decimal  "max_length",           :precision => 12, :scale => 3
    t.decimal  "max_width",            :precision => 12, :scale => 3
    t.decimal  "max_height",           :precision => 12, :scale => 3
    t.datetime "created_at"
    t.datetime "updated_at"
    t.float    "average_kms_per_day"
  end

  add_index "truck_categories", ["id"], :name => "index_truck_categories_on_id"

  create_table "truck_sizes", :force => true do |t|
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "truck_types", :force => true do |t|
    t.string   "name"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.boolean  "is_temperature_controlled"
  end

  create_table "users", :force => true do |t|
    t.string   "login"
    t.string   "email"
    t.string   "crypted_password",            :limit => 40
    t.string   "salt",                        :limit => 40
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "remember_token"
    t.datetime "remember_token_expires_at"
    t.string   "name",                        :limit => 40
    t.string   "mobile_number",               :limit => 20
    t.integer  "facility_id"
    t.string   "fax_number",                  :limit => 20
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.boolean  "is_management"
    t.string   "designation",                 :limit => 25
    t.string   "filter"
    t.boolean  "notify_by_email",                            :default => false
    t.boolean  "notify_by_sms",                              :default => false
    t.integer  "company_id"
    t.string   "api_key",                     :limit => 60
    t.integer  "privilege_group_id"
    t.datetime "logged_in_at"
    t.string   "current_user_token"
    t.datetime "last_login_attempt"
    t.integer  "unsuccessful_login_attempts",                :default => 0
    t.datetime "accepted_term_at"
    t.boolean  "is_disabled",                                :default => false
    t.datetime "disabled_at"
    t.datetime "last_sign_in_at"
    t.string   "reference_1"
    t.string   "vertical"
    t.integer  "sign_in_count"
    t.datetime "current_sign_in_at"
    t.string   "current_sign_in_ip"
    t.string   "last_sign_in_ip"
    t.datetime "password_expire_date"
    t.string   "landline_number",             :limit => 20
    t.string   "generated_crypted_password",  :limit => 40
    t.datetime "generated_password_date"
    t.string   "disable_reason",              :limit => 100
    t.integer  "primary_user_id"
  end

  add_index "users", ["api_key"], :name => "index_users_on_api_key"
  add_index "users", ["company_id"], :name => "index_users_on_company_id"
  add_index "users", ["email"], :name => "index_users_on_email"
  add_index "users", ["facility_id"], :name => "index_users_on_facility_id"
  add_index "users", ["login"], :name => "index_users_on_login"

  create_table "vehicle_availabilities", :force => true do |t|
    t.integer  "service_provider_id"
    t.integer  "creator_company_id"
    t.integer  "vehicle_id"
    t.string   "vehicle_number",             :limit => 15
    t.integer  "truck_category_id"
    t.datetime "available_date"
    t.datetime "expiry_date"
    t.string   "available_at_facility_id"
    t.string   "available_at_city",          :limit => 50
    t.string   "available_at_state",         :limit => 50
    t.integer  "coordinate_id"
    t.string   "driver_name",                :limit => 50
    t.string   "driver_mobile_number",       :limit => 20
    t.integer  "lane_id"
    t.string   "current_location",           :limit => 50
    t.string   "status",                     :limit => 30
    t.string   "notes"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "country_code",               :limit => 2
    t.datetime "checkin_time"
    t.string   "ref1"
    t.string   "ref2"
    t.string   "ref3"
    t.string   "ref4"
    t.string   "driver_license_number"
    t.string   "model_number"
    t.string   "tyre_number"
    t.string   "ref5"
    t.integer  "driver_id"
    t.boolean  "is_check_in"
    t.integer  "gate_id"
    t.boolean  "is_empty"
    t.string   "manifest_or_challan_number"
    t.string   "document_status"
    t.string   "vehicle_health_status"
    t.string   "odometer_reading"
    t.boolean  "driver_license_valid"
    t.string   "task_notes"
    t.string   "reason_for_reject"
  end

  add_index "vehicle_availabilities", ["status"], :name => "index_vehicle_availabilities_on_status"
  add_index "vehicle_availabilities", ["vehicle_id"], :name => "index_vehicle_availabilities_on_vehicle_id"

  create_table "vehicle_check_in_approval_task_types", :force => true do |t|
    t.integer  "vehicle_check_type_id"
    t.integer  "task_type_id"
    t.boolean  "is_editable"
    t.boolean  "is_default"
    t.datetime "created_at",            :null => false
    t.datetime "updated_at",            :null => false
  end

  create_table "vehicle_utilizations", :force => true do |t|
    t.integer  "challan_id"
    t.integer  "lane_id"
    t.decimal  "weight_capacity",           :precision => 12, :scale => 3
    t.decimal  "weight_utilized",           :precision => 12, :scale => 3
    t.decimal  "volume_capacity",           :precision => 12, :scale => 3
    t.decimal  "volume_utilized",           :precision => 12, :scale => 3
    t.datetime "created_at"
    t.datetime "updated_at"
    t.decimal  "chargable_weight_utilized", :precision => 12, :scale => 3
  end

  create_table "vehicle_weight_records", :force => true do |t|
    t.integer  "transport_order_id"
    t.integer  "weight_recorded_at_facility_id"
    t.decimal  "gross_weight",                                 :precision => 12, :scale => 3
    t.string   "gross_weight_measure",           :limit => 10
    t.datetime "gross_weight_time"
    t.string   "gross_weight_reported_by",       :limit => 40
    t.integer  "gross_weight_recorded_by_id"
    t.decimal  "tare_weight",                                  :precision => 12, :scale => 3
    t.string   "tare_weight_measure",            :limit => 10
    t.datetime "tare_weight_time"
    t.string   "tare_weight_reported_by",        :limit => 40
    t.integer  "tare_weight_recorded_by_id"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  add_index "vehicle_weight_records", ["transport_order_id"], :name => "index_vehicle_weight_records_on_transport_order_id"

  create_table "vehicles", :force => true do |t|
    t.string   "registration_number",           :limit => 20
    t.string   "owners_name",                   :limit => 100
    t.string   "permit_number",                 :limit => 50
    t.string   "chasis_number",                 :limit => 50
    t.string   "insurance_number",              :limit => 50
    t.string   "insurancecopy_file_name"
    t.string   "insurancecopy_content_type"
    t.integer  "insurancecopy_file_size"
    t.string   "rcbookcopy_file_name"
    t.string   "rcbookcopy_content_type"
    t.integer  "rcbookcopy_file_size"
    t.string   "vehicle_category"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.string   "insurance_with",                :limit => 60
    t.string   "engine_number",                 :limit => 25
    t.integer  "truck_category_id"
    t.string   "manufacturer_name"
    t.string   "manufactured_on"
    t.string   "manufacturer_model"
    t.boolean  "np_available"
    t.datetime "permit_expiring_at"
    t.string   "fc_status"
    t.boolean  "is_blacklisted"
    t.string   "blacklist_reason_code"
    t.text     "notes"
    t.integer  "gps_device_id"
    t.integer  "managed_by_company_id"
    t.integer  "owned_by_company_id"
    t.datetime "insurance_expiring_at"
    t.datetime "fc_expiring_at"
    t.integer  "manufactured_year"
    t.string   "fastag_number"
    t.string   "pollution_control_number"
    t.datetime "pollution_control_expiring_at"
  end

  add_index "vehicles", ["id"], :name => "index_vehicles_on_id"
  add_index "vehicles", ["registration_number"], :name => "index_vehicles_on_registration_number"

  create_table "vendor_branch_relationships", :force => true do |t|
    t.integer  "vendor_id"
    t.integer  "facility_id"
    t.datetime "created_at",  :null => false
    t.datetime "updated_at",  :null => false
  end

  create_table "waypoint_mappings", :force => true do |t|
    t.integer  "coordinate_pair_id"
    t.integer  "waypoint_id"
    t.integer  "sequence"
    t.integer  "hours_from_origin"
    t.integer  "minutes_from_origin"
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
  end

  create_table "waypoints", :force => true do |t|
    t.string   "name",             :limit => 256
    t.string   "address",          :limit => 512
    t.string   "city",             :limit => 50
    t.string   "state",            :limit => 50
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at"
    t.datetime "updated_at"
    t.integer  "geo_fence_radius"
  end

  create_table "zones", :force => true do |t|
    t.integer  "facility_id"
    t.string   "zone",        :limit => 64
    t.integer  "creator_id"
    t.integer  "updater_id"
    t.datetime "created_at",                :null => false
    t.datetime "updated_at",                :null => false
  end

end
