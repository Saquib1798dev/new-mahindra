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

module ServiceProvidersHelper
  def show_title(company, string, is_partner=false, is_vendor=true, show_back=true)
    str = "<h3>".html_safe #Safe
    if is_partner == true
      partner_type = is_vendor == true ? VENDOR : CUSTOMER
      str += "#{string}: #{company.try(:name)}"
      str += link_to(image_tag('back.png', :alt => 'cancel', :title => 'Go back to partner page', :class => 'tipsy') , edit_partner_path(company, :partner => partner_type)) if show_back
    else
      str += "#{string}"
      str += link_to(image_tag('back.png', :alt => 'cancel', :title => 'Go back', :class => 'tipsy'), service_provider_path(company)) if show_back
    end
    str += "</h3>".html_safe #Safe
  end

  def show_lane_title(company, string, lane_type, req_back_btn=false)
    str = "<h3> ".html_safe #Safe
    str += "#{string}" 
    str += link_to(image_tag('back.png', :alt => 'cancel', :title => 'Go back to index page', :class => 'tipsy') , service_provider_lanes2_index_path(company, lane_type: lane_type)) if req_back_btn 
    str += "</h3>".html_safe #Safe
    str
  end

  def show_vendor_tabnav_if_required(is_vendor=false)
    tabnav :vendor if is_vendor == true
  end

  def show_customer_tabnav_if_required(is_customer=false)
    tabnav :customer if is_customer == true
  end

  def show_products_tabnav_if_required(is_not_customer=false)
    tabnav :products if is_not_customer == true
  end

  def show_users_tabnav_if_required (is_user_tab=false)
    tabnav :users if is_user_tab
  end

  def show_pod_dashboard_tabnav_if_required
    tabnav :pod
  end

  def show_corporate_tabnav_if_required(is_corporate=false)
    tabnav :corporate if is_corporate
  end

  def link_to_invoice_reference_range(company)
    if company.invoice_reference_ranges
      link_to content_tag(:span,'Cust. Invoice Number Range'), service_provider_invoice_reference_ranges_path(service_provider_id: company.id, type: "invoice_range"), :class => "button"
    else
      link_to content_tag(:span,'Cust. Invoice Number Range'), new_service_provider_invoice_reference_range_path(company, type: "invoice_range"), :class => "button"
    end
  end

  def link_to_vendor_invoice_range(company)
    if company.invoice_reference_ranges
      link_to content_tag(:span,'Vend. Invoice Reference Range'), service_provider_invoice_reference_ranges_path(service_provider_id: company.id , type: "invoice_ref_range"), :class => "button"
    else
      link_to content_tag(:span,'Vend. Invoice Reference Range'), new_service_provider_invoice_reference_range_path(company, type: "invoice_ref_range"), :class => "button"
    end
  end

  def link_to_lr_range(company, current_company=nil)
    lr_range = company.lr_ranges.find_by_facility_id(nil)
    current_company.nil? ? (link_to content_tag(:span,'LR Range'), lr_ranges_path( company_id: company.try(:id)), :class => "button") :
                           (link_to content_tag(:span,'LR Range'), lr_ranges_path( company_id: company.try(:id), customer_id: current_company.id), :class => "button")
                           
  end

  def link_to_pickup_request_range(company, current_company=nil)
    pr_range = company.lr_ranges.find_by_facility_id(nil)
    current_company.nil? ? (link_to content_tag(:span,'PickupRequest Range'), pickup_request_ranges_path( company_id: company.try(:id)), :class => "button") :
                           (link_to content_tag(:span,'PickupRequest Range'), pickup_request_ranges_path( company_id: company.try(:id), customer_id: current_company.id), :class => "button")
  end

  def link_to_customer_note_range(company)
    if company.customer_note_ranges
      link_to content_tag(:span,'CustomerNote Range'), service_provider_customer_note_ranges_path(service_provider_id: company.id), :class => "button"
    else
      link_to content_tag(:span,'CustomerNote Range'), new_service_provider_customer_note_range_path(company), :class => "button"
    end
  end

  def link_to_vendor_note_range(company)
    if company.vendor_note_ranges
      link_to content_tag(:span,'VendorNote Range'), service_provider_vendor_note_ranges_path(service_provider_id: company.id), :class => "button"
    else
      link_to content_tag(:span,'VendorNote Range'), new_service_provider_vendor_note_range_path(company), :class => "button"
    end
  end


  def services_pso_name(provided_service, current_company)
    str = "".html_safe #Safe
    count = 0
    i = provided_service.provided_service_options.size
    provided_service.provided_service_options.each do |opt|
      count += 1
      if opt.is_disabled
        str += "#{opt.service_option_full_name(current_company)}"
        str += image_tag('deactivated.png', :alt => 'disabled', :title => 'Disabled', :class => 'tipsy')
      else
        str += "#{opt.service_option_full_name(current_company)}"
      end
      str += ", " if count != i
    end
    str
  end

  def link_to_seal_ranges(company, current_company=nil)
    seal_range = company.seal_ranges.find_by_facility_id(nil)
    current_company.nil? ? (link_to content_tag(:span,'Seal Number Range'), seal_ranges_path( company_id: company.try(:id)), :class => "button") :
                           (link_to content_tag(:span,'Seal Number Range'), seal_ranges_path( company_id: company.try(:id), customer_id: current_company.id), :class => "button")
  end

  def link_to_custom_ranges(company, current_company=nil)
    custom_range = company.custom_ranges.find_by_facility_id(nil)
    current_company.nil? ? (link_to content_tag(:span,'Custom Range'), custom_ranges_path( company_id: company.try(:id)), :class => "button") :
                           (link_to content_tag(:span,'Custom Range'), custom_ranges_path( company_id: company.try(:id), customer_id: current_company.id), :class => "button")
  end
end
