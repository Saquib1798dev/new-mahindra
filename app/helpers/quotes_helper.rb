# == Schema Information
#
# Table name: requests
#
#  id                                  :integer          not null, primary key
#  requester_id                        :integer
#  origin_facility_id                  :integer
#  destination_facility_id             :integer
#  is_pickup_from_door                 :boolean
#  is_drop_to_door                     :boolean
#  pickup_requested_at                 :datetime
#  delivery_requested_at               :datetime
#  status                              :string(255)
#  mode                                :string(255)
#  expires_at                          :datetime
#  creator_id                          :integer
#  updater_id                          :integer
#  created_at                          :datetime
#  updated_at                          :datetime
#  weight_measure                      :string(10)
#  volumetric_weight                   :decimal(12, 3)
#  weight                              :decimal(12, 3)
#  pickup_area                         :string(255)
#  delivery_area                       :string(255)
#  payment_mode                        :string(255)
#  additional_notes                    :string(255)
#  additional_email                    :string(255)
#  consignment_value                   :integer
#  additional_mobile                   :string(20)
#  is_booked                           :boolean          default(FALSE)
#  consignee_company_name              :string(255)
#  origin_input                        :string(255)
#  destination_input                   :string(255)
#  consignor_user_id                   :integer
#  consignee_user_id                   :integer
#  consignor_company_name              :string(255)
#  creator_shipper_facility_id         :integer
#  is_full_load                        :boolean          default(FALSE)
#  number_of_trucks_required           :integer
#  ready_for_pickup_at                 :datetime
#  reason_for_closing                  :integer
#  reason_for_closing_additional_text  :string(255)
#  new_response_entered_flag           :boolean          default(FALSE), not null
#  truck_type_id                       :integer
#  truck_size_id                       :integer
#  truck_category_id                   :integer
#  distance                            :integer
#  o_city_id                           :integer
#  d_city_id                           :integer
#  origin_coordinate_id                :integer
#  destination_coordinate_id           :integer
#  consignor_company_id                :integer
#  consignee_company_id                :integer
#  type                                :string(20)
#  requestable_id                      :integer
#  requestable_type                    :string(25)
#  invoice_number                      :string(20)
#  additional_contact_name             :string(30)
#  parent_request_id                   :integer
#  is_consolidated_request             :boolean          default(FALSE)
#  instructions                        :text
#  documentation_ids                   :text
#  origin_region_radius                :integer
#  destination_region_radius           :integer
#  rfp_start_date                      :date
#  rfp_end_date                        :date
#  rfp_due_date                        :date
#  mediator_id                         :integer
#  enroute_location_type               :string(30)       default("no_enroute_location")
#  number_of_pieces                    :string(20)
#  consignment_contents_count          :integer          default(0)
#  service_option_id                   :integer
#  vehicle_availability_id             :integer
#  weight_updated_manually             :boolean
#  destination_country_code            :string(2)
#  origin_country_code                 :string(2)
#  proposal_request_header_id          :integer
#  target_price                        :decimal(12, 3)   default(0.0)
#  is_roundtrip                        :boolean          default(FALSE)
#  response_uom                        :string(255)
#  consignor_name                      :string(100)
#  consignor_email                     :string(50)
#  consignor_phone                     :string(20)
#  consignee_name                      :string(100)
#  consignee_email                     :string(50)
#  consignee_phone                     :string(20)
#  volume                              :decimal(12, 3)
#  volume_measure                      :string(10)
#  is_service_provider_created_request :boolean          default(FALSE)
#
# Indexes
#
#  index_requests_on_invoice_number                       (invoice_number)
#  index_requests_on_parent_request_id                    (parent_request_id)
#  index_requests_on_requestable_id_and_requestable_type  (requestable_id,requestable_type)
#  index_requests_on_status_and_consignee_company_id      (status,consignee_company_id)
#  index_requests_on_status_and_consignor_company_id      (status,consignor_company_id)
#  index_requests_on_status_and_requester_id              (status,requester_id)
#

module QuotesHelper

  def add_road_consignment_content_link(quote_form)
    quote_form.fields_for :consignment_contents, quote_form.object.consignment_contents.build, :child_index => 'NEW_RECORD' do |consignment_form|
      link_to_function ' +add item', "if(!$('tr.request').is(':visible')){$('tr.request').show();}else{$('#lr_contents_table').append('#{escape_javascript(render(partial: '/pickup_requests/road_consignment_content', locals: { consignment_form: consignment_form }))}');}"
    end
  end

  def address_book_cities
    if current_user.present?
      current_user.facility.company.facilities.reject { |f| f.city.blank? }.map { |c| "#{c.print_name}" }
    else
      []
    end
  end

  def phone_number
    if current_user.present?
      if current_user.mobile_number
        current_user.mobile_number
      elsif current_user.facility.phone_number
        current_user.facility.phone_number
      else
        nil
      end
    end
  end

  def email
    if current_user && current_user.email
      current_user.email
    end
  end

  def booked_response(quote)
    quote.booked_service_provider_response
  end

  def print_service_provider_response(quote)
    current_quote_responses = (@responses.presence || quote.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status != ?", Response::CANCELED)).collect { |response| response if response.request_id == quote.id}.reject{ |response| response.nil?}

    css_class_name = ''
    if !quote.is_booked && !quote.is_closed_or_canceled?
      str = current_quote_responses.collect do |current_quote_response|
        print_service_provider_response_line(quote, current_quote_response, css_class_name)
      end
    else
      str = current_quote_responses.collect do |current_quote_response|
        print_service_provider_response_line(quote, current_quote_response, css_class_name, is_closed_quote=true)
      end
    end
    str.safe_join_for_html("")
  end

  def print_service_provider_response_line(quote, current_quote_response, css_class_name, is_closed_quote=false)
    if current_quote_response.initialized? || current_quote_response.total.nil?
      # is_closed_quote ? "&nbsp;" : image_tag("pending.png", :alt => "Pending Response", :title => "Pending Response")
      str = is_closed_quote ? safe_empty_string :  ""
    elsif current_quote_response.responded?
      str = safe_empty_string
      if current_quote_response.try(:request).present? && current_quote_response.request.is_a?(ProposalRequest)
        str += "#{currency_code(current_user)} #{current_quote_response.get_charge_line_items.select{|c| c.total_charge > 0 || (c.unit_measure != RatingRule::ABSOLUTE && c.unit_charge > 0)}.map(&:unit_charge).map(&:to_f).sum}"
      else
        str += display_total(current_quote_response)
      end
      if quote.is_road? && current_quote_response.is_full_load?
        str += " (FTL)"
      elsif quote.is_road? && current_quote_response.is_partial_load?
        str += " (LTL)"
      end
      str = safe_empty_string + link_to(str, correct_request_response_path(quote, current_quote_response), :class => css_class_name) + safe_br
      str << base_charge_indicator(quote, quote.responses.where("responses.status != ?", Response::CANCELED).all) if !current_quote_response.is_booked && (!quote.is_a?(ProposalRequest) || quote.proposal_request_header.try(:show_lowest_quote))
    end
    str
  end

  def freight_charge_text_action(quote)
    current_quote_responses = (quote.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED])).collect { |response| response if response.request_id == quote.id}.reject{ |response| response.nil?}
    response = current_quote_responses.detect { |r| !r.is_booked }
    response = response.blank? ? current_quote_responses.detect { |r| r.is_booked } : response
    str = safe_space
    if response.present?
      charges = response.return_or_build_charge_line_items(response.request.is_full_load)
      str = safe_empty_string
      fright_charge = charges.select { |line_item| line_item.description ==  RatingRule::FREIGHT_CHARGE }.first
      if fright_charge.present? && fright_charge.unit_charge.to_i != 0
        str << content_tag(:span, fright_charge.unit_charge.to_f)
        str << safe_space
      else
        str << hidden_field_tag("response_id[]",response.id)
        str << text_field_tag("freight_value_#{response.id}",0,size: 6)
        str << safe_space
        str << select_box_value_for_frieght(response,fright_charge)
      end
    end
    str
  end

  def select_box_value_for_frieght(response,frieght)
    if frieght.fixed
      hidden_field_tag("unit_measure_#{response.id}",frieght.unit_measure)
    else
    if frieght.read_only || frieght.fixed || !frieght.new_record?
      hidden_field_tag("unit_measure_#{response.id}",frieght.unit_measure)
    elsif (response.is_a?(ProposalResponse) || (response.try(:request).present? && response.request.is_a?(ProposalRequest)))
      if response.try(:request).try(:response_uom).present?
          content_tag(:span, response.request.response_uom)
        else
          select_tag("unit_measure_#{response.id}",options_for_select(response.unit_measure_list(frieght).map{|me| [me,me] })).gsub('Absolute', 'Per Trip').gsub('Per Ton Km', 'PTPK').html_safe #Safe
        end
      else
        select_tag("unit_measure_#{response.id}",options_for_select(response.unit_measure_list(frieght).map{|me| [me,me] }))
      end
    end
  end
      
  def service_provider_action(quote)
    if !quote.quote? && quote.booked_response
    str =   safe_empty_string
    _requestable = quote.requestable
    if (_requestable.is_a?(Manifest) && _requestable.can_reassign_procurement?) ||  (((_requestable.is_a?(Lr) || _requestable.is_a?(VehicleOrder)) && _requestable.can_reassign_procurement?(current_user))) || quote.can_reject_quote_booking?
      str << facebox_link_to(content_tag(:span, "Reject"), :url => reject_booked_response_quote_path(quote, from_ba: true), :html => {:class => "button"}, :method => :get) if has_privilege?(:reassign_transporter)
      str << safe_space
    end
    if can_generate_lr_or_vhc?(_requestable)
     if _requestable.is_a?(Lr) && _requestable.outsourced?
      str << link_to(content_tag(:span, "Record Pickup"), record_pickup_form_path(:procurement_id => quote.booked_response.try(:id), from_ba: true), class: "button", method: :get)
     else
      str << link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Generate LR/VHC', :class => 'tipsy_tag'),
                                                                            new_procurement_challan_path(quote.booked_response, from_ba: true))
     end
    end
    elsif quote.is_booked || quote.is_closed_or_canceled?
      safe_space
    else
    str =   safe_empty_string
      current_quote_responses = (@responses.presence || quote.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED])).collect { |response| response if response.request_id == quote.id}.reject{ |response| response.nil?}
      if (current_quote_responses.size == 1 && current_quote_responses.first.initialized?) || (quote.is_a?(Quote) && quote.load_tendering_procurement_request? && current_quote_responses.first.total.nil?)
        if !quote.is_a?(Quote) || has_privilege?(:define_rate_in_unrated_requests)
          str += link_to image_tag("reply.png", :alt => "Enter Response", :title => "Enter Response"), correct_edit_request_response_path(quote, current_quote_responses.first)
        end
      else
        first_response = current_quote_responses.detect { |r| !r.is_booked } #First unbooked response

        if first_response.present?
          if !quote.is_a?(Quote) && has_privilege?(:multiple_responses_from_transporter)
            str << link_to(image_tag("reply.png", :alt => "Enter Response", :title => "Enter Response"), correct_new_request_response_path(quote, :mediator_id=>first_response.try(:mediator_id), :service_provider_id=> first_response.service_provider_id)) 
          end

          # TODO this is wrong way of doing things
         if !quote.is_a?(Quote) || has_privilege?(:define_rate_in_unrated_requests)
          str << link_to(image_tag("refine.png", :alt => "Refine", :title => "Refine response", :class => 'tipsy_tag'), 
                       correct_refine_request_responses_path(quote, :r_id => first_response.try(:id), :mediator_id => first_response.try(:mediator_id), :service_provider_id => first_response.try(:service_provider_id)))
         end
        end
      end
      if  quote.quote?
        str << common_hold_link(quote, "Request")  if current_user.has_privilege?(:add_request_hold)
        str << common_unlock_link(quote,"Request") if current_user.has_privilege?(:remove_request_hold)
      end

      response = current_quote_responses.detect(&:responded?) ? current_quote_responses.detect(&:responded?) :
          current_quote_responses.detect { |r| !r.is_booked }

      str << service_provider_created_request_response_action(response)
      str
    end
    str
  end

  def show_procure_for_original_request(quote)
    str =   safe_empty_string
    current_quote_responses = (@responses.presence || quote.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED])).collect { |response| response if response.request_id == quote.id}.reject{ |response| response.nil?}
    response = current_quote_responses.detect(&:responded?) ? current_quote_responses.detect(&:responded?) :
          current_quote_responses.detect { |r| !r.is_booked }
    if has_privilege?(:procure_against_quote) && quote.procurable?(nil, current_user) && !quote.is_booked?
       str << link_to(image_tag("procure.png", :alt => "Procure", :title => "Procure", :class => 'tipsy_tag'), procurements_path(requestable_params(quote).merge(:response_id => response&.id)))
    end
    str
  end

  def service_provider_created_request_response_action(response)
    quote = response.try(:request)
    return "" if quote.blank?
    str = safe_empty_string
    str << link_to(image_tag('message.png', :alt => 'Send Email', :title => 'Send email to Shipper', :id => 'quote_btn_message', :class => 'tipsy_tag'), :action => 'sh_email_form', :controller => correct_request_sym(quote).to_s.pluralize, :id => quote.id, :sp_response_id => response.id)
    str << facebox_link_to(image_tag('write.png', :alt => 'Record Event', :title => 'Record Event', :id => 'quote_record_event', :class => 'tipsy_tag') , :url => new_event_path(:eventable_type => base_model_name(response), :eventable_id => response.id), :method => :get)
    str << facebox_link_to(image_tag("attach.png", :alt => 'Attach Documents', :title => 'Attach Documents', :id => 'quote_btn_attach', :class => 'tipsy_tag'), :url => new_attachment_path(:attachable_type => base_model_name(response), :attachable_id => response.id), :method => :get)
    return str if quote.is_closed?
    str << link_to(image_tag("printer.png", :alt => 'Print', :title => 'Print', :id => 'quote_btn_print', :class => 'tipsy_tag'), print_quote_response_path(quote, response), 'data-popup' => true)
    if quote.is_service_provider_created_request && quote.request_creator.try(:company_id) == current_company.try(:id)
      str << facebox_link_to(image_tag("cross.png", :alt => "Cancel", :title => "Cancel", :class => "tipsy_tag"), :url => cancel_form_request_path(quote), :method => :get) if has_privilege?(:can_cancel_requests) && quote.can_cancel?
      str << link_to(content_tag(:span, "Book"), direct_book_quote_response_path(quote, response), class: 'button') if !response.is_booked && !quote.is_booked && !response.disabled? && print_service_provider_response(quote).present? && !quote.holds.present?
    elsif quote.respond_to?(:requestable) && quote.requestable.is_a?(Quote) && quote.requestable.load_tendering_request?
      str << facebox_link_to(content_tag(:span, 'Accept'), :url => procurement_request_multiple_vendor_quote_responses_path(quote, response: response.id),  :html => {:class => "button"},:method => :get) if quote.number_of_trucks_required > 1 && !response.is_booked && !quote.is_booked && !response.disabled? && print_service_provider_response(quote).present?
      str << link_to(content_tag(:span, "Accept"), direct_book_quote_response_path(quote, response), class: 'button') if quote.number_of_trucks_required == 1 && !response.is_booked && !quote.is_booked && !response.disabled? && print_service_provider_response(quote).present?
      str << link_to(content_tag(:span, "Reject"), reject_proposal_request_response_path(quote, response), class: 'button', method: :put)
    else
      str << link_to(content_tag(:span, "Reject"), reject_proposal_request_response_path(quote, response), class: 'button', method: :put)
    end
    str
  end


  def print_quote_closing_reason(quote)
    if quote.is_closed?
      quote.reason_for_closing
    # Assuming quote is not booked with the current service provider;
    # we ensure this while fetching quotes for service provider dashboard.
    elsif quote.is_booked?
      response = quote.booked_service_provider_response
      out = "Booked with another service provider"
      if response.total.present?
        out = out + " (#{currency_code(current_user)} #{response.total} #{response.transit_time})"
      end
      link_to(out, compare_quote_responses_path(quote))
    end
  end

  def setup_request(quote)
    quote.tap { |quote|
      quote.consignment_contents.build if quote.consignment_contents.blank?
    }
  end
  alias :setup_quote :setup_request

  def setup_tmp_quote(quote)
    quote.tap { |quote|
      quote.consignor_company_name = quote.shipper.try(:name)
      quote.consignor_company_id = quote.shipper_id
      quote.consignment_contents.build if quote.consignment_contents.blank?
    }
  end

  def build_empty_consignment_content_if_required(quote)
    last_content = quote.consignment_contents.last
    if last_content.blank?
      last_content = quote.consignment_contents.build
    elsif last_content.new_record?
    else
      last_content = quote.consignment_contents.build
    end
    last_content
  end

=begin
  def events_link(quote)
    events_count = quote.events_count
    ret = "" 
    if quote && quote.lr
     ret = link_to("#{quote.lr.number} : #{quote.lr.state.humanize}", event_log_quote_path(quote))
    end
    if events_count > 0
     # ret = ret + " #{events_count} " + link_to(image_tag("email.png"), event_log_quote_path(quote))
     # ret = ret + "<br \>" + link_to(pluralize(events_count, 'Message'),  event_log_quote_path(quote))
      ret = link_to(events_count,  event_log_quote_path(quote))
    end
    ret = "&nbsp;" if ret.blank?
    ret
  end
=end

  def events_link(quote)
    if quote.present?
      #events_count = quote.events_count
      str = safe_empty_string
      # 'AS' [18May2010]
      #if quote.lrs.present?
      #  str = "<span class='small'>"+link_to(events_count,  consignment_path(quote.lr), :class => 'strong') + pluralize(events_count, 'message')[/\s\w+$/] + '&nbsp;&nbsp;'
      #else
        #str = "<span class='small'>"+link_to(events_count,  event_log_quote_path(quote), :class => 'strong') + pluralize(events_count, 'message')[/\s\w+$/] + '&nbsp;&nbsp;'
        # commented
        # str = link_to(events_count,  event_log_quote_path(quote), :class => 'strong tipsy_tag', :title => 'See events') + '&nbsp;&nbsp;'
        # comment end
      #end
      str + facebox_link_to(image_tag('write.png', :alt => 'Record Event', :title => 'Record Event', :id => 'quote_record_event', :class => 'tipsy_tag') , :url => new_event_path(:eventable_type => base_model_name(quote), :eventable_id => quote.id), :method => :get)
      # 'AS' [18May2010]
    end
  end

  def can_be_editable_by_ba(quote, current_company)
    return true unless quote.is_a?(Quote)
     service_provider = Company.where(id: quote.service_provider_id).last
     service_provider.try(:shipx_customer?)
  end

  def pickup_ready_time(quote)
    quote.ready_for_pickup_at.try(:strftime, "%d %b %Y")
  end

  def consignment_content_id_if_not_new(consignment_content)
    consignment_content.new_record? ? "" : "id=consignment_content_#{consignment_content.id}"
  end

  def shipper_action_links_for_booked_quote(quote)
    out = safe_empty_string
    if quote.is_booked && !quote.is_a?(ProposalRequest)
      if permitted_to?(:service_provider_reassignment, :quotes) && quote.lrs.blank?
        out << facebox_link_to(image_tag('reassign.png', :alt => 'Reject', :title => 'Reject booking', :class => 'tipsy_tag'), :url => reject_booked_response_quote_path(quote), :method => :get)
      end
      if permitted_to?(:create, :lrs) #&& quote.lrs.blank?
        if quote.created?
          out << link_to(image_tag("create_lr.png", :alt => "Create LR", :title => "Create new consignment", :class => 'tipsy_tag'), new_quote_lr_path(quote), :id => "create_lr")
        end
        if quote.is_ftl? && quote.created?
          #out << link_to(image_tag("truck.png", :alt => "Assign Vehicle", :title => "Assign Vehicle and Driver", :class => 'tipsy_tag'), assign_vehicle_quote_lrs_path(quote))
        end
      end
    end
    out << common_action_links_for_quote(quote, false)
    content_tag("span", out, :class => 'dashboard_links')
  end

  def request_procurement_link(quote)
    safe_empty_string.tap do |out|
      if service_provider? && quote.created?
        if has_privilege?(:procure_against_request) && quote.procurable?
          procure_button = quote.holds.present? ? link_to(image_tag('procure.png', :alt => 'Procure', :title => "Request is on Hold", :class => 'tipsy_tag')) : link_to(image_tag("procure.png", :alt => "Procure", :title => "Procure", :class => 'tipsy_tag'), procurements_path(requestable_params(quote)))
          out << procure_button
        end
        if has_privilege?(:create_challan_against_request) && quote.is_full_load && !quote.procurement_req_is_booked? && quote.number_of_trucks_required == 1 && !quote.spot_authorization_required?
          create_challan_button = quote.holds.present? ?  link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => "Request is on Hold", :class => 'tipsy_tag')) : link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => 'Create Challan Now', :class => 'tipsy_tag'), new_challan_now_path(requestable_params(quote)))
          out << create_challan_button
        elsif has_privilege?(:create_challan_against_request) && quote.is_full_load && !quote.procurement_req_is_booked? && quote.number_of_trucks_required == 1 && quote.spot_authorization_required?
          create_challan_button = quote.holds.present? ? out << link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => "Request is on Hold", :class => 'tipsy_tag')) : facebox_link_to(image_tag('create_challan_now.png', :alt => 'Create Challan', :title => 'Create Challan Now', :class => 'tipsy_tag'),
                                                        :url => new_market_vehicle_auth_path(request_id: quote.id), :method => :get)
           out << create_challan_button
        end
      end
    end
  end

  def request_create_lr_link(quote)
    out = safe_empty_string
    if permitted_to?(:create, :lrs) && quote.created? && !(has_privilege?(:procure_against_request) || has_privilege?(:create_challan_against_request))
      if quote.is_ftl?
        out << link_to(image_tag("truck.png", :alt => "Assign Vehicle", :title => "Assign Vehicle and Driver", :class => 'tipsy_tag'), assign_vehicle_quote_lrs_path(quote))
      end
      out << link_to(image_tag("create_lr.png", :alt => "Create LR", :title => "Create new consignment", :class => 'tipsy_tag'), new_quote_lr_path(quote), :id => "create_lr")
    end
    out
  end

  def request_create_lrs_link(quote)
    out = safe_empty_string
    if permitted_to?(:create, :lrs) && quote.created? && !(has_privilege?(:procure_against_request) || has_privilege?(:create_challan_against_request))
      out << link_to(image_tag("create_multi_lr.png", :alt => "Create Multiple LRs", :title => "Create Multiple consignments", :class => 'tipsy_tag'), new_lrs_quote_lrs_path(quote), :id => "create_lr")
    end
    out
  end

  def complete_lr_creation_link(quote)
    out = safe_empty_string
    if permitted_to?(:create, :lrs) && quote.created? && !(has_privilege?(:procure_against_request) || has_privilege?(:create_challan_against_request))
        out << facebox_link_to(image_tag("stop_lrs.png", :alt => "End Consignment Creation", :title => "Complete Consignment Creation", :class => "tipsy_tag"), :url => complete_consignments_creation_form_quote_path(quote), :method => :get)
    end
    out
  end

  def service_provider_action_links_for_booked_quote(quote)
    out = safe_empty_string
    if !quote.is_canceled? && quote.is_booked? && quote.quote?
      out << request_procurement_link(quote)
      out << request_create_lr_link(quote)
      out << request_create_lrs_link(quote)
      out << complete_lr_creation_link(quote)
    end
    out << common_action_links_for_quote(quote, false)
    content_tag("span", out, :class => 'dashboard_links')
  end

  def common_action_links_for_quote(quote, generate_tag=true, is_proc_req = false)
    out = safe_empty_string
    current_quote_responses = (@responses.presence || quote.responses.where(service_provider_id: current_user.employed_by_id).where("responses.status not in (?)", [Response::CANCELED, Response::REFINED])).collect { |response| response if response.request_id == quote.id}.reject{ |response| response.nil?}
    response = current_quote_responses.detect(&:responded?) ? current_quote_responses.detect(&:responded?) : current_quote_responses.detect { |r| !r.is_booked }
    if has_privilege?(:procure_against_quote) && quote.procurable?(nil, current_user) && !quote.is_booked?
      out << link_to(image_tag("procure.png", :alt => "Procure", :title => "Procure", :class => 'tipsy_tag'), procurements_path(requestable_params(quote).merge(:response_id => response&.id)))
    end
    if quote.quote?
    out << common_hold_link(quote, "Request")  if current_user.has_privilege?(:add_request_hold)
    out << common_unlock_link(quote,"Request") if current_user.has_privilege?(:remove_request_hold)
    end
    out << facebox_link_to(image_tag('message.png', :alt => 'Send Message', :title => 'Send message', :id => 'quote_btn_message', :class => 'tipsy_tag'), :url => new_message_path(:messageable_type => base_model_name(quote).underscore , :messageable_id => quote.id), :method => :get)
    out << events_link(quote) unless is_proc_req
    out << facebox_link_to(image_tag("attach.png", :alt => 'Attach Documents', :title => 'Attach Documents', :id => 'quote_btn_attach', :class => 'tipsy_tag'), :url => new_attachment_path(:attachable_type => base_model_name(quote), :attachable_id => quote.id), :method => :get) unless is_proc_req
    out << link_to(image_tag("printer.png", :alt => 'Print', :title => 'Print', :id => 'quote_btn_print', :class => 'tipsy_tag'), print_quote_path(quote), 'data-popup' => true) if quote.is_a?(Quote) && !quote.is_canceled? && !is_proc_req
    if has_privilege?(:edit_charges) && quote.respond_to?(:consignments_created?) && !quote.is_canceled? && !quote.consignments_created? && booked_response(quote).present?
      out << link_to(image_tag(currency_symbol(current_user), :alt => "Edit", :title => "Edit charge", :class => 'tipsy_tag'), correct_edit_request_response_path(quote, booked_response(quote)))
    end
    if has_privilege?(:can_cancel_requests) && quote.can_cancel?
      out << facebox_link_to(image_tag("cross.png", :alt => "Cancel", :title => "Cancel", :class => "tipsy_tag"), :url => cancel_form_request_path(quote), :method => :get)
    end
    unless current_company.is_a?(ServiceProvider) && !current_company&.shipx_customer? 
      if has_privilege?(:manage_supplementary_service_orders) && booked_response(quote).present?
        out <<  link_to(image_tag('picklist.png', alt: "Service Order", title: 'Create Service Order', class: 'tipsy_tag'), new_service_order_path(provided_for_type: 'Request', provided_for_id: quote.id ), id:"create_service_order" )
      end
    end 
    generate_tag == true ? content_tag("span", out, :class => 'dashboard_links') : out
  end
  alias :common_action_links_for_request :common_action_links_for_quote

  def has_documentation_remarks?(quote)
    quote.present? && !quote.is_a?(ProposalRequest) && quote.is_booked && quote.documentation_remarks
  end

  def lr_links(quote)
    if quote.valid_tos.present?
      str = "<table class='invisible_table' style='vertical-align:top;'><tbody>".html_safe #Safe
      quote.valid_tos.each do |lr|
        str << "<tr><td>".html_safe #Safe
        if lr.is_a?(Lr)
          str << link_to(lr.number, consignment_path(lr))
        else
          str << "#{lr.number}"
        end
        if lr.pickup_vehicle_number.present?
          str << "(#{lr.pickup_vehicle_number})"
        end
        str << "</td></tr>".html_safe #Safe
      end
      str << "</tbody></table>".html_safe #Safe
      str
    end
  end

  def show_procurement_requests(quote)
    if service_provider? && quote.valid_procurement_requests.present? && !quote.is_canceled?
      str = "<table class='invisible_table' style='vertical-align:top;'>".html_safe #Safe
      str << "<tbody>".html_safe #Safe
      quote.valid_procurement_requests.each do |pr|
        str << "<tr>".html_safe #Safe
        str << "<td>".html_safe + link_to(pr.reference_number, quote_responses_path(pr)) #Safe
        if !pr.is_booked?
          str << safe_empty_string + " (" + link_to(rfq_status(pr), quote_responses_path(pr)) + ")" if has_privilege?(:procure_against_request)
        else 
          if pr.transport_orders.present?
            str << safe_empty_string + " (" + link_to("#{pluralize(pr.transport_orders.size, 'challan')}", challans_manifests_path(:challan_ids => pr.transport_orders.map(&:id))) + ")"
          else
            str << " (0 challans)" 
          end
          if pr.created? && !pr.spot_authorization_required?
          str << safe_empty_string + link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Create LR/VHC', :class => 'tipsy_tag'), 
                                                                                  new_procurement_challan_path(pr.booked_response)) 
          elsif pr.created? && pr.spot_authorization_required? && pr.market_vehicle_auths.present? && pr.market_vehicle_auths.last.can_create_challan
          str << safe_empty_string + link_to(image_tag('document.png', :alt => 'LR/VHC', :title => 'Create LR/VHC', :class => 'tipsy_tag'), 
                                                                                  new_procurement_challan_path(pr.booked_response)) 

          end
          if permitted_to?(:service_provider_reassignment, :procurements) && pr.can_reject_booking?
            str << safe_empty_string + facebox_link_to(image_tag('reassign.png', :alt => 'Reject', :title => 'Reject booking', :class => 'tipsy_tag'), 
                                                        :url => reject_booked_response_quote_path(pr), :method => :get)
          end
        end
        str << "</td></tr>".html_safe #Safe
      end
      str << "</tbody></table>".html_safe #Safe
      str
    else
      safe_space
    end
  end

  def print_lowest_base_unit_charge(quote)
    lowest_base_unit_charge = quote.lowest_base_unit_charge
    lowest_base_unit_charge.present? ? "#{currency_code(current_user)} #{lowest_base_unit_charge}" : '--'
  end

  def base_charge_indicator(quote, current_quote_responses)
    lowest = quote.lowest_base_unit_charge
    sp_lowest = quote.lowest_base_unit_charge_in(current_quote_responses)

    if lowest.present? && sp_lowest.present?
      if lowest < sp_lowest
        image_tag("cross_old.png", :alt => 'high', :title => 'higher than lowest quote', :class => 'tipsy_tag') + safe_space + safe_space
      else
        image_tag("tick.png", :alt => 'low', :title => 'lowest quote', :class => 'tipsy_tag') + safe_space + safe_space
      end
    else
      ""
    end
  end

  def can_generate_lr_or_vhc?(requestable)
    return false if requestable.challan.present? && requestable.challan.dispatched?
    flag = false
    if requestable.is_a?(Manifest)
      flag = has_privilege?(:create_challan_against_trip)
    elsif requestable.is_a?(Lr)
      flag = service_provider? && has_privilege?(:create_challan_against_consignment)
    elsif requestable.is_a?(Quote) && requestable.quote?
      flag = has_privilege?(:create_challan_against_request) && requestable.pickup_request_type == 'Truck'
    end
    return flag
  end

  def can_show_book?(quote)
    return false unless quote.response_can_be_booked
    return true unless quote.procurement_request?
    return true unless quote.requestable.is_a?(Quote)
    quote.requestable.is_booked
  end

end
