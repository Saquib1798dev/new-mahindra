# == Schema Information
#
# Table name: companies
#
#  id                             :integer          not null, primary key
#  name                           :string(60)
#  created_at                     :datetime
#  updated_at                     :datetime
#  creator_id                     :integer
#  updater_id                     :integer
#  type                           :string(255)
#  tt_marketing_channel           :string(20)
#  terms_and_conditions           :boolean
#  state                          :string(10)       default("created")
#  website                        :string(255)
#  is_booking_agent               :boolean
#  frequency_of_shipping          :string(255)
#  show_names                     :boolean          default(FALSE)
#  logo_file_name                 :string(255)
#  logo_content_type              :string(255)
#  logo_file_size                 :integer
#  logo_updated_at                :datetime
#  generate_customer_invoices     :boolean
#  generate_self_billing_invoices :boolean
#  should_auto_book_requests      :boolean
#  cst_number                     :string(25)
#  st_number                      :string(25)
#  generate_documentation_info    :boolean          default(FALSE)
#  is_payment_enabled             :boolean          default(FALSE)
#  is_mediator                    :boolean          default(FALSE)
#  is_transporter                 :boolean          default(FALSE)
#  is_fleet_owner                 :boolean          default(FALSE)
#  is_broker                      :boolean          default(FALSE)
#  outbound_api_url               :string(150)
#  email_notification_sender_id   :string(255)
#  theme                          :string(32)
#  short_code                     :string(25)
#  host_url                       :string(127)
#  sms_sender_id                  :string(6)
#  password_scheme                :string(24)
#  code                           :string(64)
#  gps_integration_class          :string(48)
#  tracking_url_scheme            :string(255)
#  ready_for_pickup_interval      :integer
#  tracking_integration_class     :string(255)
#  curvature                      :float
#  default_average_kms_per_day    :float
#  validate_vehicle_type          :boolean          default(FALSE)
#  accepted_term_required         :boolean          default(FALSE)
#  appointment_lead_days          :integer
#  accounting_category            :string(255)
#
# Indexes
#
#  index_companies_on_name  (name)
#  index_companies_on_type  (type)
#

module ShippersHelper
end
