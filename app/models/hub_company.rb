class HubCompany < Company
#removed the pan_number method and moved it to Company
has_many :all_provided_services, :dependent => :destroy, :class_name => 'ProvidedService', :foreign_key =>  'service_provider_id'
has_many :all_provided_service_options,     through: :all_provided_services, source: :provided_service_options
end

# == Schema Information
#
# Table name: companies
#
#  id                                    :integer          not null, primary key
#  name                                  :string(255)
#  created_at                            :datetime
#  updated_at                            :datetime
#  creator_id                            :integer
#  updater_id                            :integer
#  type                                  :string(255)
#  tt_marketing_channel                  :string(20)
#  terms_and_conditions                  :boolean
#  state                                 :string(10)       default("created")
#  website                               :string(255)
#  is_booking_agent                      :boolean
#  frequency_of_shipping                 :string(255)
#  show_names                            :boolean          default(FALSE)
#  logo_file_name                        :string(255)
#  logo_content_type                     :string(255)
#  logo_file_size                        :integer
#  logo_updated_at                       :datetime
#  generate_customer_invoices            :boolean
#  generate_self_billing_invoices        :boolean
#  should_auto_book_requests             :boolean
#  cst_number                            :string(25)
#  st_number                             :string(25)
#  generate_documentation_info           :boolean          default(FALSE)
#  is_payment_enabled                    :boolean          default(FALSE)
#  is_mediator                           :boolean          default(FALSE)
#  is_transporter                        :boolean          default(FALSE)
#  is_fleet_owner                        :boolean          default(FALSE)
#  is_broker                             :boolean          default(FALSE)
#  outbound_api_url                      :string(150)
#  email_notification_sender_id          :string(255)
#  theme                                 :string(32)
#  short_code                            :string(25)
#  host_url                              :string(127)
#  sms_sender_id                         :string(6)
#  password_scheme                       :string(24)
#  code                                  :string(64)
#  gps_integration_class                 :string(48)
#  tracking_url_scheme                   :string(255)
#  ready_for_pickup_interval             :integer
#  tracking_integration_class            :string(255)
#  curvature                             :float
#  default_average_kms_per_day           :float
#  validate_vehicle_type                 :boolean          default(FALSE)
#  accepted_term_required                :boolean          default(FALSE)
#  appointment_lead_days                 :integer
#  accounting_category                   :string(255)
#  vertical                              :string(255)
#  analytics_enabled                     :boolean
#  shipment_should_have_customer_rate    :boolean          default(FALSE)
#  shipment_should_have_vendor_rate      :boolean          default(FALSE)
#  shipment_should_have_service_lane     :boolean          default(FALSE)
#  password_expiration_interval          :integer
#  lr_range_inherit_from_company_id      :integer
#  seal_number_not_required              :boolean          default(FALSE)
#  sms_integration_class                 :string(255)
#  eta_based_on                          :string(255)
#  is_generic_customer                   :boolean
#  consignor_address_type                :string(255)
#  consignee_address_type                :string(255)
#  system_generated_code                 :boolean          default(FALSE)
#  compute_google_based_eta              :boolean          default(FALSE)
#  unloading_hours                       :float
#  company_ref1                          :string(255)
#  company_ref2                          :string(255)
#  company_ref3                          :string(255)
#  company_group_id                      :integer
#  customer_book_closure_date            :date
#  payment_terms                         :string(255)
#  eway_bill_process_requirement         :string(255)
#  eway_api_integration_class_name       :string(255)
#  create_trip_always_for_vehicle_indent :boolean          default(FALSE)
#  provision_cycle_period                :string(255)
#  provision_cycle_starting_date         :integer
#  customer_delivery_feedback_required   :boolean          default(FALSE)
#  revenue_provision_required            :boolean          default(FALSE)
#  cost_provision_required               :boolean          default(FALSE)
#  can_request_revise_invoice            :boolean          default(FALSE)
#  auto_recompute_eta                    :boolean          default(FALSE)
#  auto_book_procurement                 :string(255)
#  e_invoice_integration_class           :string(255)
#  time_zone                             :string(255)
#  route_planning_api_integration_class  :string(255)
#  lr_invoice_number_uniqueness_by       :text
#  sso_config_id                         :integer
#  delivery_verification_required        :boolean
#  ptl_tracking_integration_class        :string(255)
#  allow_ewb_ownership_transfer          :boolean
#  use_acft                              :boolean          default(FALSE)
#  gst_pan_number_validation_type        :string(255)      default("none")
#  company_type                          :string(255)
#  default_tds_percentage_id             :integer
#  digital_signature_adapter             :string(255)
#
# Indexes
#
#  index_companies_on_name  (name)
#  index_companies_on_type  (type)
#
