class QuoteServiceProviderResponse < Response
  def quote
    @quote ||= request
  end

  def selectable_event_types
    EventMasterRecord.selectable_by_type('QuoteServiceProviderResponse').where(name: eligible_event_types)
  end

  def eligible_event_types
    active_event_types = [Event::GENERAL]
    return active_event_types
  end

  def event_location_facility_list(user, event_type=nil)
    f_array = [serving_facility, delivery_facility].compact.map { |f| [f.full_name, f.id] }
    (user.try(:facility_list).to_a + f_array).uniq
  end

end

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
