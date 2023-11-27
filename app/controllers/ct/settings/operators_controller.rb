class Ct::Settings::OperatorsController < Uiapi::UiapisController
   # filter_access_to :all

  def index
    # @seats = Ct::SeatAssignment.where(shift_id: @shift.id).includes(:seat).map(&:seat).sort_by { |s| s.number.to_i }
    @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
    @group = params[:group_id].present? ? @groups.find(params[:group_id]) : @groups.first
    respond_to do |format|
      format.html
    end
  end

  def assignment_form
    if params[:op_id].present?
      @operator_assignment = Ct::OperatorAssignment.find_by_id(params[:op_id])
      @group = @operator_assignment.group
      @groups = [@group]
      @operator_assignments = [@operator_assignment]
      @op = true
    else
      @groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
      @group = params[:group_id].present? ? @groups.find(params[:group_id]) : @groups.first
      @operator_assignments = @group.operator_assignments
    end
    if params["from_react"].to_s == "true"
      respond_to do |format|
        format.json {render json: {group_id: @group.id, account_manager: @group.try(:account_manager).try(:name).presence || "",
          operators: @operator_assignments.map{ |op| {
            id: op.id, 
            customers_list: op.customers_list, 
            name: op.try(:operator).try(:name_and_privilege_group)      
          }},
        customers: current_user.employed_by.primary_customers.select{ |c| @group.all_customers_list.map(&:to_i).include?(c.id)}.map { |u| {label: u.name, value: u.id} }}, status: 200 }
      end
    else
      render layout: "application_react"
    end
      # @seats = Ct::SeatAssignment.where(shift_id: @shift.id).includes(:seat).map(&:seat).sort_by { |s| s.number.to_i }
  end

  def delete_assignment
    operator_assignment = Ct::OperatorAssignment.find_by_id(params[:id])
    operator_assignment.destroy
    if params[:view].to_s == "true"
      redirect_to ct_settings_operators_path(group_id: params[:group_id])
    else
      redirect_to assignment_form_ct_settings_operators_path(group_id: params[:group_id])
    end
  end

  def save_assignment
    @group = Ct::Group.where(company_id: current_user.employed_by.id).find(params[:group_id])
    errors = []
    
    params[:operator].each { |op_id|
      assignment_record = op_id["user_id"].present? ? Ct::OperatorAssignment.fetch_or_create(op_id["user_id"], @group.id) : Ct::OperatorAssignment.find_by_id(op_id["id"])
      if assignment_record.present?
        assignment_record.customers_list = op_id["customers_list"]
        unless assignment_record.save!
          errors << assignment_record.errors.full_messages
        end
      end
    } if params[:operator].present?

    respond_to do |format|
      if errors.present?
        flash[:error] = errors.join(', ')
        format.json {render json: {message: errors.join(', '), group_id: @group.id}, status: :unprocessable_entity }
      else
        flash[:success] = "Operators assignment saved"
        format.json {render json: {message: "Operators assignment saved", group_id: @group.id}, status: 200 }
      end
    end
  end
end
