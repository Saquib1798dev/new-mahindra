class VehicleCheckInApprovalTaskType < ActiveRecord::Base
  include VehicleCheckTypes
  belongs_to :task_type, class_name: 'Ct::TaskType'  
  scope :fetch_vehicle_check_in_approval_task_types, ->(company_id) {joins(:task_type).where("ct_task_types.company_id = ? and ct_task_types.active = ?",company_id,true).order('created_at DESC')}

  validate :check_vehicle_check_in_approval_task_types
  attr_accessor :current_user_id

  def vehicle_check_type_name
    VehicleCheckInApprovalTaskType::Type[vehicle_check_type_id].keys[0]
  end


  private

  def check_vehicle_check_in_approval_task_types
     company = User.find(current_user_id).employed_by     
       vehicle_check_types = company.task_types.map{|tt| tt.vehicle_check_in_approval_task_types.map(&:vehicle_check_type_id) }.flatten
     if id.present?
         already_exsists = VehicleCheckInApprovalTaskType.find(id)
         vehicle_check_types.delete_if{|v| v == already_exsists.vehicle_check_type_id}
       end
       if vehicle_check_types.include?(vehicle_check_type_id)
          errors.add(:vehicle_check_type_id, " already assigned to some other task type")
       end
  end
end

# == Schema Information
#
# Table name: vehicle_check_in_approval_task_types
#
#  id                    :integer          not null, primary key
#  vehicle_check_type_id :integer
#  task_type_id          :integer
#  is_editable           :boolean
#  is_default            :boolean
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#
