class AutoTaskAssignmentOnCreate
  def auto_assign(params)
    task = params[:task]
    return unless task.present?
    group = task.group
    valid_shifts = Ct::Shift.where(id: task.valid_shifts)
    earliest_shift = Ct::Shift.earliest_shift(valid_shifts, Time.now).try(:first) 
  	operators = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id in (?)", earliest_shift.try(:id)).select{|o| o.customers_list.include?(task.customer_id.to_s)}
  	if operators.count == 1
  		task.update_attributes({operator_id: operators.last.try(:operator).try(:id), status: Ct::Task::ASSIGNED})
  	end
  end
end
  