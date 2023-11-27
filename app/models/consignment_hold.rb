class ConsignmentHold < ActiveRecord::Base
  belongs_to :lr
  belongs_to :category_code, :foreign_key => 'reason_code_id'
  
  validates_presence_of :hold_type
  validates_inclusion_of :hold_type, in: Proc.new { |h|  CategoryCode.code_objects_for(HOLD, h.lr.try(:shipx_customer_id)).map(&:name) }

  after_save :update_lr_delay_reason_code
  after_save :xapian_reindex_lr
  after_destroy :xapian_reindex_lr

  attr_accessor :added

  EWAY_VALIDATION_HOLD = 'Eway Bill Hold'

  # special hold types with business logic attached
  HOLD_ON_PERMITS = 'Waiting for Permits'
  HOLD_ON_DACC = 'DACC'
  HOLD_ON_DISCREPANCY = 'Discrepancy'
  HOLD_ON_MATERIAL = 'Material Hold'
  CONSIGNEE_HOLD   = 'Consignee Hold'
  COD_HOLD         = 'COD'
  TO_PAY_HOLD      = 'To-Pay'
  UGC_HOLD         = 'UGC Hold'

  DISPATCH_HOLD_TYPES = [HOLD_ON_MATERIAL, HOLD_ON_PERMITS]
  DELIVERY_HOLD_TYPES = [HOLD_ON_DACC, CONSIGNEE_HOLD, COD_HOLD, TO_PAY_HOLD, UGC_HOLD]
  DISPLAY_HOLD_TYPES = DISPATCH_HOLD_TYPES + DELIVERY_HOLD_TYPES
  
  def self.hold_event_description(hold_type)

    "Hold '#{hold_type}' added"
  end

  def self.release_event_description(hold_type, type='removed')
    case hold_type
    when HOLD_ON_PERMITS then "Permit Received; Awaiting physical dispatch"
    else "Hold '#{hold_type}' #{type}"
    end
  end

  def allow_action?(action, params={})
    case action
    when :add_to_manifest
      can_add_to_manifest?(params[:manifest])
    when :deliver_lr
      can_deliver_lr?(params[:lr])
    else
      raise ShipxException.new("Consignment Hold: unknown action", self)
    end
  end

  def stop_action?(action, params={})
    !allow_action?(action, params)
  end

  def reason
    category_code.try(:name)
  end

  def self.remove_hold_details(lr, task, attrs, user )
      return unless lr.present? && task.present? && attrs[:state].present?
      lr_holds = lr.holds.where(id: task.hold_id)
      return unless lr_holds.present?
      lr_holds.delete_all unless attrs[:state] == "rejected"
      event_type = attrs[:state] == "rejected" ? Event::REJECTED : Event::RELEASED_FROM_HOLD
      description_type = attrs[:state] == "rejected" ? "not removed" : "removed"
      event_master_record_id = EventMasterRecord.where(entity_type: lr.class.name, name: event_type).first.try(:id)
            lr.events.create!(creator_id: user&.id,
                              event_type: event_type,
                              event_master_record_id: event_master_record_id,
                              occurred_at: Time.current,
                              event_location_facility_id: lr.current_location_facility_id,
                              description: [ConsignmentHold.release_event_description(task&.task_rule&.hold_type, description_type), attrs[:ct_task][:notes], "" ].reject(&:blank?).join(' - '))
      lr.save!
  end

  def hold_type_id(_name, company_id)
    CategoryCode.code_objects_for_name(_name, HOLD, company_id).last&.id
  end

  private 

  def can_deliver_lr?(lr)
    false  # cannot deliver on any hold
  end

  def can_add_to_manifest?(manifest)
    return false unless manifest.present?
    # Permit hold can be added to pickup manifest. DACC can be added to non delivery manifest
    (hold_type == HOLD_ON_PERMITS && manifest.pickup?) ||
      (DELIVERY_HOLD_TYPES.include?(hold_type) && !manifest.delivery?)
  end

  def xapian_reindex_lr
    lr.xapian_reindex
  end

  def update_lr_delay_reason_code
    return nil if reason_code_id.blank?
    [lr.master_lr, lr.outsourced_lr].compact.uniq.each do |lr|
      lr.update_attributes!(:reason_for_delay_code_id => reason_code_id)
    end
  end
end

# == Schema Information
#
# Table name: consignment_holds
#
#  id             :integer          not null, primary key
#  hold_type      :string(255)
#  lr_id          :integer
#  remarks        :string(255)
#  reason_code_id :integer
#
# Indexes
#
#  index_consignment_holds_on_lr_id  (lr_id)
#
