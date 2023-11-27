class HoldTypeTaskType < ActiveRecord::Base
  belongs_to :hold_type
  belongs_to :task_type, class_name: 'Ct::TaskType'
  scope :fetch_hold_task_types, ->(company_id) {joins(:task_type).where("ct_task_types.company_id = ? and ct_task_types.active = ?",company_id,true).order('created_at DESC')}

  validate :check_hold_task_type 
  attr_accessor :current_user_id

  private

  def check_hold_task_type
  	company = User.find(current_user_id).employed_by     
    hold_types = company.task_types.map{|tt| tt.hold_type_task_types.map(&:hold_type_id) }.flatten
    if id.present?
      already_exsists = HoldTypeTaskType.find(id)
      hold_types.delete_if{|v| v == already_exsists.hold_type_id}
    end
  	if hold_types.include?(hold_type_id)
  		errors.add(:hold_type_id, " already assigned to some other task type")
  	end
  end

end

# == Schema Information
#
# Table name: hold_type_task_types
#
#  id           :integer          not null, primary key
#  hold_type_id :integer
#  task_type_id :integer
#  creator_id   :integer
#  updater_id   :integer
#  created_at   :datetime
#  updated_at   :datetime
#
