# == Schema Information
#
# Table name: facilities
#
#  id                                             :integer          not null, primary key
#  name                                           :string(255)
#  phone_number                                   :string(255)
#  company_id                                     :integer
#  created_at                                     :datetime
#  updated_at                                     :datetime
#  address_line1                                  :string(255)
#  address_line2                                  :string(255)
#  address_line3                                  :string(255)
#  city                                           :string(50)
#  state                                          :string(50)
#  pin                                            :string(8)
#  creator_id                                     :integer
#  updater_id                                     :integer
#  fax_number                                     :string(20)
#  is_primary                                     :boolean
#  is_address_book                                :boolean
#  is_ship_to_address                             :boolean          default(FALSE)
#  is_ship_from_address                           :boolean          default(FALSE)
#  primary_user_id                                :integer
#  is_booking_address                             :boolean          default(FALSE)
#  district                                       :string(30)
#  facility_category_id                           :integer
#  provides_weighing_service                      :boolean          default(FALSE)
#  tin                                            :string(25)
#  track_inventory                                :boolean
#  is_trans_shipment_facility                     :boolean          default(FALSE)
#  inventory_facility_id                          :integer
#  track_inventory_by_location                    :boolean
#  country_code                                   :string(2)
#  printer                                        :string(255)      default("none")
#  code                                           :string(64)
#  is_product_invoice_required_for_consignments   :boolean          default(FALSE)
#  is_consignment_value_required_for_consignments :boolean          default(FALSE)
#  is_ref1_required_for_consignments              :boolean          default(FALSE)
#  is_ref2_required_for_consignments              :boolean          default(FALSE)
#  geo_fence_radius                               :integer
#  gst_no                                         :string(255)
#  invoice_facility_id                            :integer
#
# Indexes
#
#  index_facilities_on_city                   (city)
#  index_facilities_on_company_id_and_city    (company_id,city)
#  index_facilities_on_inventory_facility_id  (inventory_facility_id)
#

module FacilitiesHelper
  def print_facility_update_address_alert_message(facility)
    if facility.address_line1.blank? && facility.address_line2.blank?
       link = link_to "Please update the address.", edit_facility_path(facility)
       "<p class=\"alert\">#{link}</p>".html_safe #Safe
    end
  end

  def user_list(f)
    if f.new_record? || f.users.empty?
      current_company.users.collect {|u| [u.name, u.id]}
    else
      f.users.collect {|u| [u.name, u.id]}
    end
  end

  def link_to_add_calendar_exception(f)
    fields = f.fields_for :calendar_exceptions, f.object.calendar_exceptions.build, child_index: "new_cal_exp" do |builder|
      render("common_partials/calendar_exception_form", builder: builder)
    end
    link_to "+ Add", "#", data: { snippet: "#{h(fields)}" }, class: "add_snippet_calendar_exception"
  end

  def link_to_manifest_range(f)
    if f.present?
      link_to content_tag(:span,'Trip Number Range'), manifest_ranges_path(facility_id: f.try(:id)), :class => "button" 
    else
      link_to content_tag(:span,'Trip Number Range'), manifest_ranges_path(company_id: current_company.id), :class => "button"
    end
  end

  def link_to_customer_code_range
      link_to content_tag(:span,'Customer Code Range'), customer_code_ranges_path(company_id: current_company.id), :class => "button"
  end

  def link_to_vendor_code_range
      link_to content_tag(:span,'Vendor Code Range'), vendor_code_ranges_path(company_id: current_company.id), :class => "button"
  end

  def manifest_range_edit_path(manifest_range, f)
    f.present? ? edit_manifest_range_path(manifest_range, facility_id: f.id) : edit_manifest_range_path(manifest_range, company_id: current_company.id) 
  end

  def manifest_range_new_path(f)
    f.present? ? new_manifest_range_path(facility_id: f.id) : new_manifest_range_path(company_id: current_company.id)
  end

  def get_image_for_lane(lane, facility)
    case facility.id
    when lane.origin_facility_id
      "link.png"
    when lane.destination_facility_id
      "left.png"
    else
      "minus.png"
    end
  end

  def service_provider_facilities(cl)
    [['---------', nil]] + cl.map(&:facilities).flatten.compact.map { |b| [b.full_name, b.id] }
  end

  def service_provider_facility_list
    if current_user.is_management? || current_user.search_across_facilities?
      current_company.facility_list
    else
      current_user.subscribed_facility_list
    end
  end
end
