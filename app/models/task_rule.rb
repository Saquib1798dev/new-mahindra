class TaskRule < ActiveRecord::Base
  SUPPORTED_ENTITIES = ['Lr', 'Company', 'User', 'Contract', 'Vehicle','Customer','Quote', 'Request','SupplementaryServiceOrder', 'Invoice', 'Manifest', 'Challan', 'RevisionRequestHeader', "Pod"].sort
  belongs_to :company, class_name: "Company", foreign_key: :shipx_customer_id
  belongs_to :task_type, class_name: "Ct::TaskType", foreign_key: :task_type_id
  #belongs_to :hold_type, class_name: "HoldType", foreign_key: :auto_hold_type_id
  belongs_to :condition, class_name: "Condition", foreign_key: :condition_id
  validates_presence_of :event_type, :sequence, :activity, :task_type_id, :assigned_to_facility_type, :condition_id
  #validates :sequence, uniqueness: { scope: :event_type, message: "should be unique for a event type" }

  validates_inclusion_of  :assigned_to_facility_type, in: Proc.new { |h| CategoryCode.codes_for("FacilityType", nil, true) }

  def auto_hold_type
    if entity_type == 'Lr'
      CategoryCode.where(id: auto_hold_type_id, category: "HOLD").last
    else
      HoldType.where(id: auto_hold_type_id).last
    end
  end

  def hold_type
    return auto_hold_type&.hold_type if auto_hold_type.respond_to?(:hold_type)
    return auto_hold_type&.name      if auto_hold_type.respond_to?(:name)
  end

  def get_task_assigned_to_facility(event_or_task, eventable)
    return unless event_or_task.present?
    user      = event_or_task&.creator
    company   = event_or_task.shipx_customer.presence || user&.employed_by&.shipx_customer
    task_facility = nil
    if facility_type_cotegory.present? && facility_type_cotegory.reference_2 == "Yes"
      task_facility = ExtensionManager.call_extension(:get_facility_for_task, participants, trackable: eventable, facility_type: assigned_to_facility_type, supported_entities: facility_type_cotegory&.reference_1) if ExtensionManager.extensions_implemented?(:get_facility_for_task, participants)
      task_facility = task_facility.flatten&.last if task_facility.present?
    elsif assigned_to_facility_type.present? && assigned_to_facility_type == "Event Facility"
      if event_or_task.is_a?(Event)
       task_facility = event_or_task&.event_location_facility
      elsif eventable.respond_to?(:events)
       event = eventable.events.where(event_type: event_type).last
       task_facility = event&.event_location_facility
      end
    elsif assigned_to_facility_type.present? && eventable.respond_to?(:get_facility_for_task)
      task_facility = eventable.get_facility_for_task(assigned_to_facility_type, company)
    end
    task_type&.company&.facilities.include?(task_facility) ? task_facility : company&.primary_facility
  end

  def applicable?(called_for)
    return false unless condition.present?
    condition.is_condition_met?(self, called_for)
  end

  def facility_type_cotegory_id
    read_attribute(:facility_type_cotegory_id).presence || CategoryCode.where(name: assigned_to_facility_type, category: "FacilityType").last&.id
  end

  def facility_type_cotegory
    @facility_type_cotegory ||= CategoryCode.where(id: facility_type_cotegory_id).last
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :service_provider, :company_id => shipx_customer_id}
    end
  end

  def auto_closure_allowed?
    task_type.auto_closure_allowed?
  end

  def auto_close_after_hours
    task_type.auto_close_after_hours
  end

end

# == Schema Information
#
# Table name: task_rules
#
#  id                        :integer          not null, primary key
#  event_type                :string(255)
#  entity_type               :string(255)
#  sequence                  :integer
#  condition_id              :integer
#  shipx_customer_id         :integer
#  task_type_id              :integer
#  activity                  :string(255)
#  assigned_to_facility_type :string(255)
#  auto_hold_type_id         :integer
#  creator_id                :integer
#  updater_id                :integer
#  created_at                :datetime         not null
#  updated_at                :datetime         not null
#  facility_type_cotegory_id :integer
#
