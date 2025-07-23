class ProposalRequestHeader < ActiveRecord::Base
  has_many :proposal_requests, dependent: :destroy
  has_many :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
  has_many :proposal_responses, through: :proposal_requests
  has_many :booked_responses, through: :proposal_requests
  has_many :events,      as: :eventable,  dependent: :destroy
  belongs_to :requester, class_name: 'Company'

  OUTBOUND = "outbound"
  INBOUND = "inbound"
  RFP_RESPONSE_PERFORMANCE_LIMIT = 15000
  include Xmlable

  validates_uniqueness_of :reference, scope: :requester_id, message: ' must be unique'
  validates_presence_of :reference, :due_at, :starts_at, :ends_at, :requester_id, :service_option_id
  validates_inclusion_of :direction, in: [OUTBOUND, INBOUND]

  acts_as_xapian texts: [:reference, :responding_companies, :is_booked_status],
  terms: [
          [:service_provider_id_to_s, "T", "service_provider"],
          [:is_booked_status, "B", "booked_status"]
         ]

  def mark_closed_offline
    unless closed
      if SidekiqWorker.is_worker_active?(MarkClosedWorker)
        Rails.logger.info("▶ Sidekiq active - queuing MarkClosedWorker for #{self.class}(#{self.id})")
        MarkClosedWorker.perform_async(self.class.name, self.id)
      else
        Rails.logger.info("🔁 Sidekiq inactive - falling back to Delayed Job for mark_closed on #{self.class}(#{self.id})")
        self.send_later(:mark_closed)
      end
    end    
  end

  def mark_closed
    unless closed
      create_contracts and update_attribute(:closed, true)
    end
  end

  def service_provider_emails(preference=:all)
    statuses = if preference.to_sym == :all
                 Response::ACTIVE_STATUSES
               else
                 Response::ACTIVE_STATUSES - ['responded']
               end
    proposal_responses.where("responses.status" => statuses).map { |res| res.service_provider.primary_user.email }.sort.uniq
  end

  def email_xml(custom_message)
    procs = Proc.new do |op, rfp|
      op[:builder].tag!('requester-name', requester.name)
      op[:builder].tag!('due-at', TranstechHelper.notify_date(rfp.due_at))
      op[:builder].tag!('starts-at', TranstechHelper.notify_date(rfp.starts_at))
      op[:builder].tag!('ends-at', TranstechHelper.notify_date(rfp.ends_at))
      op[:builder].tag!('custom_message', custom_message)
    end
    methods = [:reference]
    to_xml(skip_instruct: true,
           only: {},
           methods: methods,
           procs: procs,
           include: {},
           root: 'rfp')
  end

  def responding_companies
    proposal_responses.
      where(status: [Response::INITIALIZED, Response::UNDER_REVIEW, Response::RESPONDED]).
      map { |response| response.service_provider.name }.join(', ')
  end

  def service_provider_id_to_s
    requester.id.to_s
  end

  def shipx_customer
    return @shipx_customer if @shipx_customer.present?
    @shipx_customer = (requester.try(:shipx_customer?) && requester) || requester.try(:shipx_customer)
  end

  def is_booked_status
    closed ? "closed" : "notclosed"
  end

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end


  def add_service_providers_offline!(lane, sp_ids)
    if SidekiqWorker.is_worker_active?(ProposalRequestHeaderAddServiceProvidersWorker)
      Rails.logger.info("ProposalRequestHeader---add_service_providers_offline!---ProposalRequestHeaderAddServiceProvidersWorker---")
      ProposalRequestHeaderAddServiceProvidersWorker.set(queue: 'addnl').perform_async(self.id, lane.id, sp_ids)
    else
      Rails.logger.info("ProposalRequestHeader---add_service_providers_offline!---DelayedJob---")
      self.send_later_with_options({queue: 'rfp'}, :add_service_providers, lane, sp_ids)
    end
  end

  def add_service_providers(lane, sp_ids)
    sp_ids.each do |sp_id| 
      service_provider = ServiceProvider.find_by_id(sp_id)
      lane.add_service_provider!(service_provider, nil)
    end
  end

  protected

  def create_contracts
    success = true

    # do not create contract if there are no accepted response
    return success if booked_responses.blank?

    service_providers_with_response = booked_responses.map do |r|
      {service_provider_id: r.service_provider_id, mediator_id: r.mediator_id , is_full_load: r.is_full_load?}
    end.uniq

    service_providers_with_response.each do |service_provider_hash|
      service_provider_id = service_provider_hash[:service_provider_id]
      mediator_id = service_provider_hash[:mediator_id]
      is_full_load_group = service_provider_hash[:is_full_load]
      service_provider = ServiceProvider.find(service_provider_id)

      # only look for full truck load services in case of RFP
      ps_option = service_provider.provided_service_options.detect do |option|
        option.provided_service.service.is_full_load == true
      end
      next if ps_option.blank?

      # create contract lanes for each proposal request
      service_provider_request_responses = booked_responses.
        select { |r| r.service_provider_id == service_provider_id }.
        select { |br| br.mediator_id == mediator_id && br.is_full_load? == is_full_load_group }.
        group_by(&:request)


      pickup_branch_id = service_provider_request_responses&.values&.first&.first&.serving_facility_id

      # create contract for the service provider
      contract = Contract.new(name: reference,
                              start_date: starts_at.to_date,
                              end_date: ends_at.to_date,
                              customer_id: requester_id,
                              vendor_id: service_provider_id ,
                              creator_company_id: requester_id,
                              credit_days: 30,
                              defined_by: is_full_load_group ? Contract::DEFINED_BY_TRUCK : Contract::DEFINED_BY_CONSIGNMENT,
                              is_cost_plus_model: false,
                              cost_plus_percentage: 0,
                              is_payment_passing_through: false,
                              invoice_from_id: pickup_branch_id,
                              provided_service_option_id: ps_option.id)
      contract.add_participant(mediator_id, PermissionedEntity::ANY_FACILITY, MANAGE, COMPANY_MEDIATOR) if mediator_id
      success &&= contract.save! # Abhinav

      service_provider_request_responses.keys.each do |proposal_request|
        contract_lane = contract.customer_lanes.build(:name=>"Lane.#{contract.name}",
                    :origin_coordinate_id => proposal_request.origin_coordinate_id,
                    :destination_coordinate_id => proposal_request.destination_coordinate_id ,
                    :map_distance => proposal_request.distance,
                    :origin_region_radius => proposal_request.origin_region_radius ,
                    :destination_region_radius => proposal_request.destination_region_radius ,
                    :should_consider_enroute_locations_old_flag => false ,
                    :is_operation_lane => false,
                    :enroute_location_type => proposal_request.enroute_location_type.blank? ? Lane::NO_ENROUTE_LOCATION: proposal_request.enroute_location_type,
                    :creator_company_id => requester_id)

        contract_lane.add_participant(mediator_id,PermissionedEntity::ANY_FACILITY,READ_WRITE,COMPANY_MEDIATOR) if mediator_id
        success &&= contract_lane.save! # Abhinav

        min_transit_time_response = service_provider_request_responses[proposal_request].min { |a,b|
          a.transit_time <=> b.transit_time
        }

        lane_service = contract_lane.lane_services.build(provided_service_option_id: ps_option.id,
          service_option_id: ps_option.service_option_id,
          transit_days: min_transit_time_response.transit_time)

        success &&= lane_service.save! # Abhinav

        service_provider_request_responses[proposal_request].each do |response|
          response.charge_line_items.each do |charge_line_item|
            charge_type = charge_line_item.description == "base_charge"  ? RatingRule::FREIGHT_CHARGE : charge_line_item.description
            rating_rule_hash = {
                :contract_id => contract.id,
                :response_id => response.id,
                :min_charges => 0 ,
                :fixed_charges => 0 ,
                :is_for_full_load => response.is_full_load?,
                :serviced_truck_category_id => response.computed_serviced_truck_category_id,
                :detention_charges => response.detention_charge,
                :number_of_free_detention_days => response.free_detention_time,
                :facility_category_id => RatingRule.facility_category_id_for(proposal_request, charge_type),
                :charge_type => charge_type,
                :start_date => contract.start_date,
                :end_date => contract.end_date
            }
            if response.is_full_load?
              rating_rule_hash.merge!(:forward_transportation_charges_per_unit => (response.number_of_trucks_suggested > 1 ?
                                              charge_line_item.total_charge / response.number_of_trucks_suggested :
                                              charge_line_item.total_charge) , :unit => RatingRule::ABSOLUTE)
            else
              rating_rule_hash.merge!(:forward_transportation_charges_per_unit => charge_line_item.unit_charge , :unit => charge_line_item.unit_measure)
            end
            lane_service.rating_rules.build(rating_rule_hash)
          end
        end
        success &&= lane_service.save!
      end
    end
    return success
  end
end

# == Schema Information
#
# Table name: proposal_request_headers
#
#  id                        :integer          not null, primary key
#  requester_id              :integer
#  starts_at                 :datetime
#  ends_at                   :datetime
#  due_at                    :datetime
#  reference                 :string(255)
#  notes                     :text
#  review_before_sending     :boolean          default(FALSE)
#  closed                    :boolean          default(FALSE)
#  service_option_id         :integer
#  direction                 :string(10)       default("outbound")
#  additional_contact_name   :string(255)
#  additional_email          :string(255)
#  additional_mobile         :string(20)
#  created_at                :datetime
#  updated_at                :datetime
#  show_lowest_quote         :boolean          default(FALSE)
#  special_instructions      :text
#  autogenerate_transporters :boolean          default(TRUE)
#
