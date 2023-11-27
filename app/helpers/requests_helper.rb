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

module RequestsHelper
  def method_missing(method,*args,&block) 
    method_name = method.to_s
    requires_handling = method_name.match( /^correct.*_request.*path/)  

    if requires_handling then
      singular = method_name.match( /_request_/ )
      obj = args ? args[0] : nil
      request_substituted_by = (
                                obj.is_a?(Quote) ? "quote" : 
                                (obj.is_a?(ProposalRequest) ? "proposal_request" : "request") 
                             ) 
      if singular 
        method_name.gsub!(/^correct_/,"").gsub!("request",request_substituted_by) 
      else 
        method_name.gsub!(/^correct_/,"").gsub!("requests",request_substituted_by.pluralize) 
        args.shift
      end

      method_id = method_name.to_sym

      self.send(method_id, *args , &block)
    else
      super(method,*args,&block) 
    end
  end
 
  def correct_request_sym(quote)
    sym = quote.class.name.underscore.to_sym
    sym == :procurement_request ? :quote : sym
  end

  def correct_requests_path(quote)
      if (quote.is_booked?) 
        correct_bookings_requests_path(quote)
      elsif quote.is_a?(Quote)
        quotes_path
      elsif quote.is_a?(ProposalRequest)
        proposal_requests_path
      end
  end
end
