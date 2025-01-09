class MarketVehicleAuth < ActiveRecord::Base
  include ExtendedProperties

  belongs_to    :request
  belongs_to    :response
  belongs_to    :service_provider,     foreign_key: "transporter_id"
  has_many      :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy

  validates_presence_of       :reason_for_hire, on: :create
  validates_presence_of       :transporter_id
  validates_presence_of       :freight_charge, on: :create
  validates_numericality_of   :freight_charge, on: :create
  validate                    :check_valid_contracts, on: :create 

  # acts_as_xapian :texts => [:requestable_number]

  extend_properties_with  :market_vehicle_first_auth_extended_properties, default: { extension_task_type_id: nil }, participants: :participants
  extend_properties_with  :market_vehicle_extended_properties, default: { can_generate_second_task: false , extn_second_level_task_type_id: nil}, participants: :participants


  SENT_FOR_APPROVAL            = "Waiting For Approval"
  APPROVED                     = "Approved"
  REJECTED                     = "Rejected"
  CANCELED                     = "Canceled"
  CLOSED                       = "Closed"
  ACTIVITYTYPE_FIRST_LEVEL     =  2
  ACTIVITYTYPE_SECOND_LEVEL    =  3
  

  def active?
    status == MarketVehicleAuth::SENT_FOR_APPROVAL
  end

  def approved?
    status == MarketVehicleAuth::APPROVED
  end

  def requestable_number
    @requestable_number ||= request.requestable.present? ? request.requestable.try(:number) : ""
  end 

  def check_valid_contracts
    return unless response.present?

    valid_contracts = self.response.find_valid_contracts_for_rate
    errors.add(:base, "Cannot request for MarketVehicle Approval, there is no Valid Contracts present", self) if !valid_contracts.present? 
  end

  def self.reason_for_rejection_list(company_id)
    CategoryCode.list_for("MarketVehicleRejectReasonCode" , true, company_id)
  end

  def reason_for_rejection
    CategoryCode.find_by_id(reject_reason_code_id.presence).try(:name)
  end

  def fetch_recent_procurements
    return unless request.present?
    
    challans = Challan.where(consignee_city: request.destination_city, 
                  consignee_state: request.destination_state, 
                  consignor_city: request.origin_city,  
                  consignor_state: request.origin_state, 
                  truck_category_id: request.requestable.truck_category_id,
                  provided_service_option_id: request.try(&:booked_response).try(&:provided_service_option_id)).last(3)
    
    return unless challans.present?
    challans.map(&:request).map(&:requestable)

  end

  #we are handling task creation from task rule framework
  # def fetch_task_type(task_type_id, current_user)
  #   if task_type_id == ACTIVITYTYPE_FIRST_LEVEL && extension_task_type_id.present?
  #      task_type = Ct::TaskType.where(id: extension_task_type_id, company_id: company_id).last
  #      raise Exception.new("TaskType configured in Extension is not present for this company and MarketVehicle cant be requested.") unless task_type.present?
  #   elsif task_type_id == ACTIVITYTYPE_SECOND_LEVEL && extn_second_level_task_type_id.present?
  #      task_type = Ct::TaskType.where(id: extn_second_level_task_type_id, company_id: company_id).last
  #      raise Exception.new("TaskType configured in Extension is not present for this company and MarketVehicle cant be requested.") unless task_type.present?
  #   else
  #      market_vehicle_check_task_types = VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(current_user.employed_by.id).where(vehicle_check_type_id: task_type_id)
  #      task_type = market_vehicle_check_task_types.last.task_type
  #   end
  #   task_type
  # end

  #we are handling task creation from task rule framework
  # def create_ct_tasks(current_user, task_type_id)
  #   company_id = current_user.employed_by
  #   task_type = fetch_task_type(task_type_id, current_user)
  #   approver   = assign_approver_for_market_vehicle_tasks(current_user.facility, current_user, task_type_id)
    
  #   if task_type.present?
  #       group = Ct::Group.find_best_match1(company_id, self.id)
  #     if group.present?
  #       tasks_obj = self.ct_tasks.create!({task_type_id: task_type.id,
  #                           task_priority: task_type.task_priority,
  #                           group_id: group.id,
  #                           operator_id: approver.presence,
  #                           status: Ct::Task::OPEN,
  #                           location_id: current_user.facility_id,
  #                           start_no_earlier_than: Time.current,
  #                           notes: ""  })

  #       tasks_obj.events.create!(:creator_id => current_user.id,
  #                         :event_type => Event::APPROVAL_TASK_CREATED,
  #                         :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(Ct::Task, Event::APPROVAL_TASK_CREATED).try(:id),
  #                         :occurred_at => Time.now,
  #                         :reported_by => current_user,
  #                         :event_location => current_user.facility_id, :description => "ApprovalTaskCreated",
  #                         )
  #       self.update_attributes!(status: MarketVehicleAuth::SENT_FOR_APPROVAL, creator_id: current_user.id ) if status != MarketVehicleAuth::SENT_FOR_APPROVAL && tasks_obj.present? && can_generate_second_task

  #       desc = approved_by.present? ? "Market Vehicle Authorization- Requested for 2nd Task Approval" : "Market Vehicle Authorization- Requested for Approval"
  #       self.try(:request).try(:requestable).events.create!(creator_id: current_user.id.presence,
  #                         event_type: Event::GENERAL,
  #                         event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.try(:request).requestable.class.name, Event::GENERAL).try(:id),
  #                         occurred_at: Time.current,
  #                         description: desc)

  #     end
  #   end
  # end

  def update_market_vehicle_auths(task, user = nil)
    task.events.create!(:creator_id => user&.id.presence || creator_id,
                      :event_type => Event::APPROVAL_TASK_CREATED,
                      :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(Ct::Task, Event::APPROVAL_TASK_CREATED).try(:id),
                      :occurred_at => Time.now,
                      :reported_by => user.presence || creator,
                      :event_location => user&.facility_id.presence || creator&.facility_id, :description => "ApprovalTaskCreated",
                      )
    self.update_attributes!(status: MarketVehicleAuth::SENT_FOR_APPROVAL ) if status != MarketVehicleAuth::SENT_FOR_APPROVAL && task.present?

    self.try(:request).try(:requestable).events.create!(creator_id: user&.id.presence || creator_id.presence,
                      event_type: Event::GENERAL,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.try(:request).requestable.class.name, Event::GENERAL).try(:id),
                      occurred_at: Time.current,
                      description: "Market Vehicle Authorization- Requested for Approval")
  end

  def assign_approver_for_market_vehicle_tasks(facility, current_user, task_type_id)
    user_subs_task_type = MarketVehicleAuth.get_task_type(current_user)    
    return unless user_subs_task_type.present?

    if can_generate_second_task
      approver = facility.company.primary_facility.users.includes(&:task_assignment).select{|a| a.task_assignments.map(&:task_type_id) & user_subs_task_type.map(&:id)}.last.try(&:id)
    else
      approver = facility.users.includes(&:task_assignment).select{|a| a.task_assignments.map(&:task_type_id) & user_subs_task_type.map(&:id) }.last.try(&:id)
    end
    
  end

  def require_corporate_approval_market_vehicle?
    false
  end 

  def update_status_and_tasks(type, rejected_params, second_task=false, user=nil, task_id = nil)
    if type == "approve"
      self.update_attributes!(status: APPROVED, approved_by: user.try(&:id))
    else
      self.update_attributes!(status: REJECTED, rejected_by: user.try(&:id), rejected_notes: rejected_params[:rejected_notes], reject_reason_code_id: rejected_params[:reject_reason_code_id]) 
    end

    self.ct_tasks.select { |task| task.close! }
    
    status = type == "approve" ? "Approved" : "Rejected"
    self.try(:request).requestable.events.create!(creator_id: user.try(&:id),
                          event_type: Event::GENERAL,
                          event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.try(:request).requestable.class.name, Event::GENERAL).try(:id),
                          occurred_at: Time.current,
                          description: "Market Vehicle Authorization- #{status}")

    #create second_task for approval based on the extension.
    task = ct_tasks.where(id: task_id).last if task_id.present?
    params = {}
    params[:state] = status
    params[:ct_task] = {}
    params[:ct_task][:notes] = ""
    task.task_completion_based_on_task_rules(params,user) if task.present? && status == "Approved"
    #self.create_ct_tasks(user, ACTIVITYTYPE_SECOND_LEVEL) if can_generate_second_task && second_task == "false"
  end

  def create_update_event(old_charge, new_charge, user)
    self.try(:request).try(:requestable).events.create!(creator_id: user&.id.presence || creator_id.presence,
                      event_type: Event::GENERAL,
                      event_master_record_id: EventMasterRecord.find_by_entity_type_and_name(self.try(:request).requestable.class.name, Event::GENERAL).try(:id),
                      occurred_at: Time.current,
                      description: "Market Vehicle Authorization charge has been updated from #{old_charge} to #{new_charge}")
  end

  def can_create_challan
    status == APPROVED
  end

  def request_number
  end

  def rejected_by_user
    return if rejected_by.nil?
    User.find_by_id(rejected_by).try(&:name)
  end 

  def approved_by_user
    return if approved_by.nil?
    User.find_by_id(approved_by).try(&:name)
  end 

  def cancel!
    return if canceled?
    self.status = MarketVehicleAuth::CANCELED
    self.save!
  end

  def canceled?
    status ==  MarketVehicleAuth::CANCELED
  end

  def self.check_approve_task_type?(current_user)
    subscribed_task_type = MarketVehicleAuth.get_task_type(current_user)
    subscribed_task_type.present? 
  end

  def self.get_task_type(current_user)
    mva_task_rules = TaskRule.where(event_type: Event::MARKET_VEHICLE_REQUEST_CREATED, shipx_customer_id: current_user.employed_by_id)
    subscribed_task_type = Ct::TaskType.where(id: mva_task_rules.map(&:task_type_id))
  end

  def company_id
    request&.shipper_id  
  end

  def shipx_customer
    company = Company.find_by_id(self.company_id)
    return company if company.try(:shipx_customer?)
  end

  def get_current_user
    return unless MarketVehicleAuth.respond_to?(:stamper_class) && MarketVehicleAuth.stamper_class.respond_to?(:stamper)
    User.find_by_id(MarketVehicleAuth.stamper_class.stamper) if MarketVehicleAuth.stamper_class.stamper.present?
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :service_provider, :company_id => company_id}
    end
  end

 
end

# == Schema Information
#
# Table name: market_vehicle_auths
#
#  id                      :integer          not null, primary key
#  request_id              :integer
#  response_id             :integer
#  transporter_id          :integer
#  status                  :string(255)
#  fleet_owner             :string(255)
#  freight_charge          :decimal(12, 3)
#  reason_for_hire         :text
#  no_of_packages          :string(255)
#  weight                  :decimal(12, 3)
#  weight_measure          :string(255)
#  volume                  :decimal(12, 3)
#  volume_measure          :string(255)
#  approved_notes          :text
#  approved_by             :string(255)
#  rejected_notes          :text
#  rejected_by             :string(255)
#  canceled_date           :datetime
#  creator_id              :integer
#  updater_id              :integer
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  reject_reason_code_id   :integer
#  transit_hours           :integer
#  advance_hire_percentage :decimal(12, 3)
#  advance_hire_amount     :decimal(12, 3)
#
# Indexes
#
#  index_market_vehicle_auths_on_request_id      (request_id)
#  index_market_vehicle_auths_on_response_id     (response_id)
#  index_market_vehicle_auths_on_transporter_id  (transporter_id)
#
