# == Schema Information
#
# Table name: responses
#
#  id                                     :integer          not null, primary key
#  request_id                             :integer
#  service_provider_id                    :integer
#  total                                  :decimal(12, 3)
#  pickup_at                              :datetime
#  delivery_at                            :datetime
#  status                                 :string(255)
#  creator_id                             :integer
#  updater_id                             :integer
#  created_at                             :datetime
#  updated_at                             :datetime
#  terms_and_conditions                   :text
#  route_description                      :text
#  option_number                          :integer
#  is_booked                              :boolean          default(FALSE)
#  transit_time                           :string(255)
#  number_of_stops                        :string(255)
#  routing_information                    :string(255)
#  serving_facility_id                    :integer
#  shipx_commission                       :integer
#  additional_notes                       :text
#  is_service_tax_included                :boolean          default(FALSE)
#  type_of_truck                          :string(255)
#  free_detention_time                    :string(255)
#  detention_charge                       :string(100)
#  is_transhipment_with_other_consignment :boolean          default(FALSE)
#  is_exclusive_of_hamali_charges         :boolean          default(TRUE)
#  fohv_percentage                        :decimal(12, 3)
#  expires_at                             :datetime
#  is_full_load_response                  :boolean
#  number_of_trucks_suggested             :integer
#  unit_for_rate_calculation              :string(10)
#  delivery_facility_id                   :integer
#  type                                   :string(30)
#  contract_id                            :integer
#  rating_rule_id                         :integer
#  mediator_id                            :integer
#  refined_response_id                    :integer
#  is_response_for_self_request           :boolean          default(FALSE)
#  provided_service_option_id             :integer
#  reason_for_reject                      :string(15)
#  reason_for_reject_additional_text      :string(255)
#  advance_hire_percentage                :decimal(12, 3)
#
# Indexes
#
#  index_quote_service_provider_responses_on_quote_id  (request_id)
#  index_responses_on_mediator_id                      (mediator_id)
#  index_responses_on_refined_response_id              (refined_response_id)
#  index_responses_on_status_and_mediator_id           (status,mediator_id)
#  index_responses_on_status_and_service_provider_id   (status,service_provider_id)
#

module ResponsesHelper
  include AdditionalCharges

  def show_flight_schedule_if_kingfisher(service_provider_id)
    if ShipxConfig::DEMO && service_provider_id == 1192 # kingfisher
      link_to("view", "/images/bangalore-delhi.jpg", :title => "view airline schedule", :class => 'tipsy_tag')
    end
  end

  def show_reject_reason_code(response)
    "(#{response.reason_for_reject_desc})" if response.reason_for_reject_desc.present?
  end

  def can_book?(quote, response)
    !response.refined? && !response.is_booked && !quote.is_booked && !response.disabled? && !response.status.eql?(Response::UNDER_REVIEW)
  end

  def under_review?(quote, response)
   if quote.is_a?(ProposalRequest)
    response.status.eql?(Response::UNDER_REVIEW) ||
      !has_privilege?(:record_rfp_response_for_transporter)
   elsif quote.is_a?(Quote)
    quote.load_tendering_procurement_request? &&
      response.status.eql?(Response::UNDER_REVIEW)
   end
  end

  def create_or_update_request_response_path(quote, response, service_provider_id=nil, mediator_id=nil)
    if response.new_record?
      correct_request_responses_path(quote, :service_provider_id => service_provider_id, :mediator_id => mediator_id)
    else
      correct_request_response_path(quote, response)
    end
  end

  def show_average_rate(quote)
    if quote.is_ftl? && quote.distance.present? && quote.truck_category.max_weight.present?
      (quote.distance * quote.truck_category.max_weight).try(:round)
    elsif quote.chargable_weight_in_kgs.present?
      quote.chargable_weight_in_kgs * 10
    end
  end

  def service_provider_profile_summary(service_provider) 
    out = safe_empty_string
    if (service_provider.present?) 
      out << "<p><b>Service Provider: </b> ".html_safe #Safe
      out << service_provider.name 
      out << "</p>".html_safe #Safe
=begin
      out << "<p>"
      out << "<b>Capabilities: </b>" 
      readable_services = [] 
      readable_services.push *(service_provider.partial_provided_services.map { |s| s.name })
      if service_provider.ftl_services.present? 
        readable_services.push *(ServicedTruckCategory.serviced_trucks(service_provider.id))
      end
      out << readable_services.join(", ")
      out << "</p>"
=end
      out
    end
  end

  def show_vehicle_availability(response)
    vehicle_availabilities = response.all_matching_vehicle_availabilities
    if vehicle_availabilities.size > 0
      out = safe_empty_string
      vehicle_availabilities.each do |vehicle_availability|
        out << safe_br
        out << vehicle_availability_status_icon(vehicle_availability)
        out << facebox_link_to(vehicle_availability.vehicle_number, :url => vehicle_availability_path(vehicle_availability), :method => :get)
      end
      out
    end
  end

  def select_vehicle_availability(quote, response, form)
    if quote.is_a?(Quote)
      vehicle_availabilities = response.all_matching_vehicle_availabilities
      if vehicle_availabilities.size > 0
        out = "<div><fieldset><ol><li>".html_safe #Safe
        out << form.label(:vehicle_availability_id, "Vehicle")
        out << form.select(:vehicle_availability_id, VehicleAvailability.list_from(vehicle_availabilities))
        out << "</li></ol></fieldset></div>".html_safe #Safe
        out
      end
    end
  end

  def booked_response_link(quote)
    link_to(reference_number(quote), quote_response_path(quote.id, quote.booked_service_provider_response.id))
  end

  def response_title
    (request.referer.present? && request.referer.split('/').last == "bookings") ? "Booking Details" : "Response Details"
  end

  def highlight_class(index)
    (index % 2) == 0 ? "hlight" : ""
  end

  def response_reference(response)
    "#{@quote.id}.#{response.option_number}"
  end

  def free_insurance_limit(response)
    # rating helper method is in application_helper
    rating(response).try(:free_insurance_limit)
  end

  def book_button_name(caller_view)
    if caller_view.present? && caller_view == "admin"
      "Confirm"
    else
      "Continue"
    end
  end

  def add_on_required?
    (@quote.is_drop_to_door || @quote.is_pickup_from_door) ? true : false
  end

  def display_star_if_shipper(document, company_id)
    if (document.is_a?(Request) && document.requester_id == company_id) ||
	(document.is_a?(TransportOrder) && document.shipper_id == company_id)
      image_tag("corp.png", :alt => 'shipper',  :title  => 'Shipper Company', :class => 'tipsy_tag')
    end
  end

  def display_name_with_star_if_shipper(company_name, document, company_id)
    str = safe_empty_string
    str += company_name
    str += display_star_if_shipper(document, company_id)
  end

  def facility_user(facility)
    if facility
      user = facility.primary_user || facility.users.first
    end
  end

  def print_insurance_charge(response)
    if response.insurance_charge != 0
      "<dt>Insurance</dt> <dd>#{currency_code} ".html_safe + response.insurance_charge.to_s + '</dd>'.html_safe #Safe
    end
  end

  def print_drop_charge(response)
    if response.drop_charge != 0
      "<dt>Delivery</dt> <dd>#{currency_code} ".html_safe + response.drop_charge.to_s + '</dd>'.html_safe #Safe
    elsif @quote.is_drop_to_door
      '<dt>Delivery</dt> <dd>Actuals</dd>'.html_safe #Safe
   end
  end

  def print_pickup_charge(response)
    if response.pickup_charge != 0
      "<dt>Pickup</dt> <dd>#{currency_code} ".html_safe + response.pickup_charge.to_s + '</dd>'.html_safe #Safe
   elsif @quote.is_pickup_from_door
     '<dt>Pickup</dt> <dd>Actuals</dd>'.html_safe #Safe
   end
  end

  def number_of_filled_responses(quote)
    quote.responses.select { |r| r.status == 'responded' }.length
  end

  def show_blank_responses_table
    "<tr class='odd'><td>&nbsp;</td>
     <td> <strong>Response awaited </strong> </td>
     <td>&nbsp;</td>
     <td>&nbsp;</td>
     <td>&nbsp;</td>
     <td>&nbsp;</td></tr>".html_safe #Safe
  end

  def print_quote_response_summary
    str = "<strong>Request</strong>: ".html_safe #Safe
    total_filled_responses    = number_of_filled_responses(@quote)
    total_number_of_responses = @quote.responses.select { |r| r.status != 'refined' }.size
    number_of_empty_responses = total_number_of_responses - total_filled_responses
    if number_of_empty_responses == total_number_of_responses
      str << "Your request has been forwarded to <strong>#{total_number_of_responses}</strong> service providers.".html_safe #Safe
    elsif total_filled_responses >= 1 && number_of_empty_responses != 0
      str << "Your have got <strong>#{total_filled_responses}/#{total_number_of_responses}</strong> replies.".html_safe #Safe
    else
      str << "Your request was forwarded to <strong>#{total_number_of_responses}</strong> service providers.".html_safe #Safe
    end
    str
  end
 
  def service_type(response)
#    response.is_full_load_response ? 'Full Truck Load' : 'Partial Truck Load'
    response.provided_service_option.try(:name)
  end

  def free_retention_days(response)
    response.is_full_load? ? response.free_detention_time : 'N/A'
  end

  def retention_charge(response)
    response.is_full_load? ? ("#{currency_code} " + response.detention_unit_charge.to_s) : 'N/A'
  end

  def charge_for(response, charge_type)
    response.is_full_load? ? ("#{currency_code} " + response.charge_for(charge_type).to_f.round(2).to_s) : 'N/A'
  end

  def supports_pickup(response)
    rating(response).try(:supports_pickup)
  end

  def supports_delivery(response)
    rating(response).try(:supports_delivery)
  end

  def supports_online_tracking(response)
    rating(response).try(:supports_online_tracking)
  end

  def base_charge(response)
    print_charge(response.base_line_item)
  end

  def service_tax(response)
    print_charge(response.service_tax_line_item)
  end

  def pickup_charge(response)
    print_charge(response.pickup_line_item)
  end

  def drop_charge(response)
    print_charge(response.drop_line_item)
  end

  def discount(response)
    print_charge(response.discount_line_item)
  end

  def lr_charge(response)
    print_charge(response.lr_charge_line_item)
  end

  def hamali_charge(response)
    print_charge(response.hamali_charge_line_item)
  end

  def road_pickup_charge(response)
    print_charge(response.road_pickup_charge_line_item)
  end

  def road_drop_charge(response)
    print_charge(response.road_drop_charge_line_item)
  end

  def print_charge(line_item)
    if line_item && line_item.total_charge > 0
      "<dt> ".html_safe + description(line_item) + " </dt> <dd> ".html_safe + charge(line_item) + " </dd>".html_safe #Safe
    end
  end

  def print_response_attribute(description, value)
    if value.present?
      "<dt> ".html_safe + description + " </dt> <dd> ".html_safe + value + "</dd>".html_safe #Safe
    end
  end

  def description(charge)
    charge = charge.description if charge.is_a?(ChargeLineItem)
    RatingRule.charge_type_descriptions[charge].presence || charge.to_s.humanize
  end

  def call_quote_method(method_name, response)
    quote = response.request
    quote.send(method_name.to_sym)
  end

  def call_service_provider_response_method(method_name, response)
    response.send(method_name.to_sym)
  end

  def delivery_required?(response)
    call_quote_method(:is_drop_to_door, response)
  end

  def road?(response)
    call_quote_method(:is_road?, response)
  end

  def is_full_load_response?(response)
    call_service_provider_response_method(:is_full_load?, response)
  end

  def is_partial_load_response?(response)
    call_service_provider_response_method(:is_partial_load?, response)
  end

  def free_detention_time(response)
    call_service_provider_response_method(:free_detention_time, response)
  end

  def detention_charge(response)
    call_service_provider_response_method(:detention_charge, response)
  end

  def expiry_date(response)
    call_service_provider_response_method(:expires_at, response).try(:strftime, "%d-%m-%Y")
  end

  def number_of_trucks(response)
    call_service_provider_response_method(:number_of_trucks_suggested, response)
  end

  def truck_type(response)
    call_service_provider_response_method(:type_of_truck, response)
  end

  def print_fohv_percentage(response)
    fohv_percentage = call_service_provider_response_method(:fohv_percentage, response)
    consignment_value = call_quote_method(:consignment_value, response)
    if consignment_value.present? and consignment_value > 0
      "#{fohv_percentage}% of consignment value #{currency_code} #{consignment_value}"
    else
      "#{fohv_percentage}% of actual consignment value"
    end
  end

  def print_free_detention_time(response)
    print_response_attribute("Free Detention Hours", free_detention_time(response))
  end

  def print_detention_charge(response)
    print_response_attribute("Detention Charge (#{currency_code}/day)", detention_charge(response))
  end

  def print_expiry_date(response)
    print_response_attribute("Quote valid until", expiry_date(response))
  end

  def print_number_of_trucks_suggested(response)
    print_response_attribute("Number of truck(s)", number_of_trucks(response))
  end

  def print_truck_type(response)
    print_response_attribute("Type of truck(s)", truck_type(response))
  end

  def print_detention_information(response)
    fdt = free_detention_time(response)
    dc  = detention_charge(response)

    str = "<h3>".html_safe #Safe
    str += " Detention charge of #{dc}" 
    str += " after free #{fdt}" if fdt.present?
    str += " </h3>".html_safe #Safe
    str
  end

  def print_rate_exclusive_or_inclusive_of_hamali_charges(response)
    if call_service_provider_response_method(:is_exclusive_of_hamali_charges, response)
      '<h3 style="padding: 0 0 0 0;">Quote <b>exclusive</b> of all loading and unloading charges</h3>'.html_safe #Safe
    else
      '<h3 style="padding: 0 0 0 0;"> Quote <b>inclusive</b> of all loading and unloading charges</h3>'.html_safe #Safe
    end
  end

  def print_message_if_transhipment_with_other_consignment(response)
    if call_service_provider_response_method(:is_transhipment_with_other_consignment, response)
      '<h3 style="padding: 0 0 0 0;">Shipment will be consolidated with other consignments</h3>'.html_safe #Safe
    end
  end

  def fohv_charge(response)
    line_item = response.fohv_charge_line_item
    if line_item && line_item.total_charge > 0
      "<dt> ".html_safe +  description(line_item) + " </dt> <dd> ".html_safe + charge(line_item) + "(#{print_fohv_percentage(response)})" + " </dd>".html_safe #Safe
    else
      "<dt> ".html_safe +  description(FOHV_CHARGE[:description]) + " </dt> <dd> ".html_safe + print_fohv_percentage(response) + " </dd>".html_safe #Safe
    end
  end

  def print_service_tax(response)
    if response.is_service_tax_included
      '<h3 style="padding: 0 0 0 0;">Quote <b>includes</b> service tax</h3>'.html_safe #Safe
    else
      service_tax_line_item = response.service_tax_line_item
      if service_tax_line_item.blank? or service_tax_line_item.total_charge <= 0
        '<h3 style="padding: 0 0 0 0;">Quote <b>does not include</b> service tax</h3>'.html_safe #Safe
      end
    end
  end

  def display_total(response)
    out = ""
    if response.request.is_a?(ProposalRequest)
      line_item = response.base_line_item
      if line_item.present?
        if response.is_full_load?
          out = "#{currency_code} #{number_with_precision(line_item.total_charge, :precision => 2)}"
        else
          out = "#{currency_code} #{number_with_precision(line_item.unit_charge, :precision => 2)}"
          if line_item.unit_measure.present?
            out << " per #{line_item.unit_measure.singularize.downcase}"
          end
        end
      end
    else
      out = "#{currency_code} #{response.total}"
    end
    if response.is_full_load?
      t = truck_type(response)
      out << " (#{t})" if t.present?
    end
    out
  end

  def display_quote_breakup(response)
    display_road_quote_breakup(response)
  end

  def display_road_quote_breakup(response)
    quote_breakup = []

    if is_full_load_response?(response)
      quote_breakup.push '<h3>Full Load Response </h3>'.html_safe #Safe
    elsif is_partial_load_response?(response)
      quote_breakup.push '<h3>Partial Load Response </h3>'.html_safe #Safe
    end

    quote_breakup.push base_charge(response)
    quote_breakup.push hamali_charge(response)
    quote_breakup.push road_pickup_charge(response)
    quote_breakup.push road_drop_charge(response)
    quote_breakup.push lr_charge(response)
    quote_breakup.push fohv_charge(response)
    quote_breakup.push service_tax(response)

    quote_breakup.select(&:present?).safe_join_for_html("")
  end

  def display_detention_and_expiry_date(response)
    quote_breakup = []
    quote_breakup.push print_expiry_date(response)
    if road?(response) and is_full_load_response?(response)
      quote_breakup.push print_free_detention_time(response)
      quote_breakup.push print_detention_charge(response)
    end
    str = ""
    quote_breakup.each {|component| str = str + component if component }
    str
  end

  def display_fine_print(response)
    quote_breakup = []
    quote_breakup.push print_service_tax(response)
    if road?(response) and is_full_load_response?(response)
      quote_breakup.push print_rate_exclusive_or_inclusive_of_hamali_charges(response)
      quote_breakup.push print_message_if_transhipment_with_other_consignment(response)
    end

    str = ""
    quote_breakup.each {|component| str = str + component if component }
    return str
  end

  def charge(line_item)
    str = ""
    if line_item.present? && line_item.total_charge.present?
      #str = line_item.currency + " " + line_item.total_charge.to_s
      str = "#{currency_code} " + line_item.total_charge.to_s
      if line_item.chargeable.is_a?(Response) && line_item.chargeable.is_partial_load? && line_item.unit_charge.present? && !line_item.is_minimum_charge
        unit_measure = line_item.unit_measure.present? ? line_item.unit_measure : @quote.weight_measure # unit_measure was added later; we don't have it present for old records.
        str = str + " (#{line_item.units} #{unit_measure.downcase} x #{currency_code} #{number_with_precision(line_item.unit_charge, :precision => 2)} per #{unit_measure.singularize.downcase})"
      end
    end
    str
  end

#  def prompt_charge(charge_component)
#    if charge_component && charge_component[:fixed]
#      charge_component[:charge].to_s
#    else
#      ""
#    end
#  end

  def shipment_from(quote)
    if quote.pickup_area.present?
      "#{quote.pickup_area}, #{quote.origin}"
    else
      quote.origin
    end
  end

  def shipment_to(quote)
    if quote.delivery_area.present?
      "#{quote.delivery_area}, #{quote.destination}"
    else
      quote.destination
    end
  end

  def pickup_area(quote)
    quote.is_pickup_from_door ? "Yes, #{quote.pickup_area}" : "No"
  end

  def delivery_area(quote)
    quote.is_drop_to_door ? "Yes, #{quote.delivery_area}" : "No"
  end

  def number_of_trucks_required(quote)
   number_of_trucks = quote.number_of_trucks_required
   number_of_trucks.present? ? number_of_trucks : 1
  end

  def performance_rating(customer_id, vendor_id)
    c = CompanyRelationship.find_by_customer_id_and_vendor_id(customer_id, vendor_id)
    if c.present?
      star_rating = c.performance_star_rating
      str = safe_empty_string + rating_img('Performance Rating', star_rating, '/images/i/Performance-Star.png')
      facebox_link_to(str, :url => performance_rating_path(:c => c.id, :s => c.vendor_id), :method => :get)
    else
      '--'
    end
  end

  def performance_stats(c)
    str=safe_empty_string
    if c.present?
      str = "<table class='invisible_table'>".html_safe #Safe
      c.performance_ratings.each do |pr|
        stats = pr.stats
          str << "<tr><td><strong>#{stats[:parameter]}</strong>:</td> <td>#{stats[:percentage]}% (#{stats[:fulfilled_count]}/#{stats[:requested_count]})</td></tr>".html_safe #Safe
      end
    end
    str
  end

  def static_rating(response)
    star = response.service_provider_rating
    if star.present?
      rating_img('Static Rating', star, '/images/i/Rating-Star.png')
    else
      ''
    end
  end

  def rating_img(rating_type, star_rating, image_name)
    if star_rating.present?
      str = safe_empty_string
      if star_rating > 0
        star_rating.round.times do
          str << "<img src='#{image_name}' alt='*' />".html_safe #Safe
        end
      end
      content_tag('span', str, :class => 'tipsy_tag', :title => "#{rating_type} - [#{star_rating} stars]")
    end
  end

#  def rate_value_for_refinement(response, charge_component)
#    if response.present?
#      charge_type = charge_component[:description]
#      line_item = response.find_line_item(charge_type)
#      if line_item.present? && line_item.total_charge.present?
#        charge_component[:fixed] ? line_item.total_charge : line_item.unit_charge
#      else
#        ''
#      end
#    else
#      ''
#    end
#  end
  def book_literal(quote) 
    if quote.is_a? ProposalRequest 
      "Accept" 
    else 
      "Book" 
    end
  end

  def fleet_owner_icon(response)
    if response.service_provider.is_fleet_owner?
      image_tag("fleet_owner.png", alt: 'fleet owner', title: 'fleet owner', class: 'tipsy_tag')
    end
  end

  def rfp_response_send_button(request, response)
    link_to(send_after_review_proposal_request_response_path(request, response)) do
      image_tag('arrow-right.png',
                alt: 'Send',
                title: 'Send request to this service provider',
                class: 'tipsy_tag',
                style: "margin-left: 2px; vertical-align: calc(-10px);")
    end
  end

  def load_tendering_response_send_button(request, response)
    link_to(send_after_review_proposal_request_response_path(request, response)) do
      image_tag('confirm_v1.1.png',
                alt: 'Send',
                title: 'Send request to this service provider',
                class: 'tipsy_tag load_tender',
                style: "margin-left: 2px; vertical-align: calc(-10px);",
                )
    end
  end

  def rfp_response_accept_button(request, response)
    facebox_link_to(content_tag(:span, book_literal(request)),
                    url: correct_book_request_response_path(request, response, full_form: 'no'),
                    method: :get,
                    html: {class: 'button'})
  end

  def rfp_response_reject_button(request, response)
    link_to(content_tag(:span, "Reject"),
            reject_proposal_request_response_path(request, response),
            class: 'button', method: :put)
  end

  def rfp_response_delete_button(request, response)
    link_to(proposal_request_response_path(request, response),
            method: :delete,
            data: { :confirm => "Delete this response?"}) do
      image_tag('cross_old.png',
                alt: 'delete',
                title: 'Delete this response',
                class: 'tipsy_tag',
                style: "margin-left: 2px; vertical-align: calc(-10px);")
    end
  end

end
