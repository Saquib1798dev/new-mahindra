class Ct::RosteringsController < Ct::BaseController
#   filter_access_to :ct_view_rostering
	before_filter :fetch_group

	def index
		if @group.present?
		    @operator_assignments = (has_privilege?(:ct_operator) || has_privilege?(:ct_operator_v2)) ? @group.operator_assignments.where(operator_id: current_user) : @group.operator_assignments
		    @operators = @operator_assignments.map{ |op| {id: op.id, customers_list: op.customers_list, name: op.try(:operator).try(:name_and_privilege_group), type: 'daygrid', minHeight: 30, maxHeight: 80, maxExpandableHeight: 80, handlers: has_privilege?(:ct_manage_rostering) ? ['click', 'creation', 'resize'] : []}}
				respond_to do |format|
		      format.html {render layout: "application_react"}
		      format.json {render json: {shifts: @shifts, operators: @operators, group: @group}}
		    end
		end
	end

	def summary
		@shifts.each do |shift| 
			shift[:type] = 'daygrid'
			shift[:minHeight] = 30
			shift[:maxHeight] = 80
			shift[:maxExpandableHeight] = 80
			shift[:handlers] =[]
		end
		respond_to do |format|
      format.html {render layout: "application_react"}
      format.json {render json: {shifts: @shifts, shift_wise_count: [], group: @group}}
    end
	end

	private

	def fetch_group
		@groups = Ct::Group.where(active: true, company_id: current_user.employed_by.id)
		@shifts = Ct::Shift.where(active: true, company_id: current_user.employed_by.id)

		if has_privilege?(:ct_supervisor) || has_privilege?(:ct_supervisor_v2)
			@groups = @groups.eager_load(:supervisor_assignments).where("ct_supervisor_assignments.user_id = ?", current_user)
			@shifts = @shifts.eager_load(:supervisor_assignments).where("ct_supervisor_assignments.user_id = ?", current_user)
		elsif has_privilege?(:ct_account_manager_v2)
			@groups = @groups.where(account_manager_id: current_user)
		elsif has_privilege?(:ct_operator) || has_privilege?(:ct_operator_v2)
			@groups = @groups.eager_load(:operator_assignments).where("ct_operator_assignments.operator_id = ?", current_user)
			@shifts = @shifts.eager_load(:operator_assignments).where("ct_operator_assignments.operator_id = ?", current_user)
		end

		shift_color_codes = {"morning" => '#9e5fff', "evening" => '#00a9ff', "afternoon" => '#cf4e42', "night" => '#4f4d4a'}		
		@shifts = @shifts.map{|_sh| {id: _sh.id, name: _sh.name, color: '#ffffff', bgColor: (shift_color_codes.detect{|k,v| _sh.name.try(:downcase).to_s.include?(k)}.try(:last).presence || '#355fd4' )}}
		@shifts << {id: '', name: "Week Off", color: '#ffffff', bgColor: '#2E8B57'}
		@group = params[:group_id].present? ? @groups.find_by_id(params[:group_id]) : @groups.first

		if @group.blank? && action_name != "index"
			redirect_to ct_rosterings_path
	  	end
	end
end