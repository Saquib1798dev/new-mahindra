class ProposalResponse < Response
  include Notifiable
  include Xmlable

  before_save :build_sent_event_if_required

  def service_provider_facilities(event=nil)
    [[serving_facility], [delivery_facility], [service_provider&.primary_facility], [event.try(:event_location_facility_for, [service_provider_id])]]
  end

  def customer_facilities(event=nil)
    request.customer_facilities(event)
  end

  def shipx_customer
    @shipx_customer ||= request.try(:shipx_customer)
  end

  def email_xml(event=nil)
    xml_for_event(event)
  end

  def sms_xml(event=nil)
    xml_for_event(event)
  end

  def shipx_message_xml(event=nil)
    xml_for_event(event)
  end

  def record_accepted_event!
    self.events.create(description: "Response accepted by requester",
                       event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::ACCEPTED).try(:id),
                       occurred_at: Time.current)
  end

  protected

  def build_sent_event_if_required
    if status_changed? && status.eql?(Response::INITIALIZED)
      self.events.build(description: "RFP Lane sent to Service Provider",
                        event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.class.name, Event::SENT).try(:id),
                        occurred_at: Time.current)
    end
  end

  def xml_for_event(event)
    procs = Array.new.tap do |a|
      a.push Proc.new { |op, rec| op[:builder].tag!('reference', rec.request.proposal_request_header.reference) }
      a.push Proc.new { |op, rec| op[:builder].tag!('due-at', TranstechHelper.notify_date(rec.request.proposal_request_header.due_at)) }
      a.push Proc.new { |op, rec| op[:builder].tag!('requester-name', rec.request.requester.name) }
      a.push Proc.new { |op, rec| op[:builder].tag!('summary', rec.request.summary) }
    end
    methods = [:status]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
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
