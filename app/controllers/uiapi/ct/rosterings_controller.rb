class Uiapi::Ct::RosteringsController < Uiapi::UiapisController
#   filter_access_to :ct_view_rostering
  before_action :fetch_group
  before_action :get_ranges, only: [:create, :update, :destroy]

  def summary
  	@shift_wise_count, week_start, week_end = [], Time.zone.parse(params[:start]).try(:to_date), Time.zone.parse(params[:end]).try(:to_date)
  	Ct::Rostering.where("(ct_rosterings.shift_id in (?) OR ct_rosterings.shift_id is null) AND scheduled_on BETWEEN ? and ?", @shifts.map{|_h| _h[:id]}, week_start, week_end).joins(:operator_assignment).where("ct_operator_assignments.group_id = ?", @group).sort_by(&:scheduled_on).group_by(&:shift_id).each do |shift_id, rosterings|
			count, rosterings = [], rosterings.count_by(&:scheduled_on)
			(week_start..week_end).to_a.each do |date|
				count << rosterings[date].to_i
			end
			@shift_wise_count << {id: shift_id.presence || '', count: count}
		end
		respond_to do |format|
      format.json {render json: {shifts: @shifts, shift_wise_count: @shift_wise_count, group: @group}}
    end
	end

  def fetch_schedules
		schedules = []
		week_start, week_end = Time.zone.parse(params[:start]).try(:to_date), Time.zone.parse(params[:end]).try(:to_date)
		@operator_assignments = (has_privilege?(:ct_operator) || has_privilege?(:ct_operator_v2)) ? @group.operator_assignments.where(operator_id: current_user) : @group.operator_assignments
		Ct::Rostering.where("(ct_rosterings.shift_id in (?) OR ct_rosterings.shift_id is null) AND scheduled_on BETWEEN ? and ?", @shifts.map{|_h| _h[:id]}, week_start, week_end).joins(:operator_assignment).where("ct_operator_assignments.group_id = ?", @group).sort_by(&:scheduled_on).group_by(&:shift_id).each do |shift_id, rosterings|
			rosterings.group_by(&:operator_assignment_id).each do |operator_assignment_id, rosterings|
				rostering, _start, _end, op = rosterings.first, rosterings.map(&:scheduled_on).min, rosterings.map(&:scheduled_on).max, rosterings.first.try(:operator_assignment)

				if _start != _end && (_start.._end).to_a.size == rosterings.size
					_start, _end = [week_start, _start].max, [week_end, _end].min
					if(_start.._end).to_a.include?(Date.today) && _start != Date.today
						schedules << {id: rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: _start, end: Date.yesterday, isReadOnly: true}
						schedules << {id: rosterings.detect{|r| r.scheduled_on == Date.today}.try(:id) || rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: Date.today, end: _end, isReadOnly: false}
					else
						schedules << {id: rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: _start, end: _end, isReadOnly: (_end < Date.today)}
					end
				else
					active_dates = rosterings.map(&:scheduled_on).sort
					active_dates.each_with_index do |date, index|
						unless date + 1.day == active_dates[index + 1]
							rostering = rosterings.detect{|r| r.scheduled_on == _start} || rostering
							if _start != date && (_start..date).to_a.include?(Date.today) && _start != Date.today
								schedules << {id: rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: _start, end: Date.yesterday, isReadOnly: true}
								schedules << {id: rosterings.detect{|r| r.scheduled_on == Date.today}.try(:id) || rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: Date.today, end: date, isReadOnly: false}
							else
								schedules << {id: rostering.id, calendarId: shift_id.to_s, title: op.try(:operator).try(:name_and_privilege_group), category: op.try(:operator).try(:name_and_privilege_group), start: _start, end: date, isReadOnly: (date < Date.today)}
							end
							_start = active_dates[index + 1]
						end
					end
				end
			end
		end
		respond_to do |format|
      format.json {render json: {schedules: schedules}}
    end
	end

	def create
		if @ranges.present? && @operator_assignment.rosterings.where("scheduled_on BETWEEN ? and ?", @ranges.sort.first, @ranges.sort.last).count > 0
			respond_to do |format|
	      format.json {render json: {message: "Already shift assigned for this period", group_id: @group.id}, status: :unprocessable_entity }
	    end
    elsif @operator_assignment.create_rostering_by_ranges!(@ranges, params[:rostering][:shift_id])
    	respond_to do |format|
	      format.json {render json: {message: "Sucessfully Created", group_id: @group.id, rostering: @operator_assignment.rosterings.find_by_scheduled_on(@ranges[0])}, status: 200 }
	    end
    else
			respond_to do |format|
	      format.json {render json: {message: @operator_assignment.errors.full_messages.uniq.try(:join, ', '), group_id: @group.id}, status: :unprocessable_entity }
	    end
	  end
	end

	def update
		old_start = [Time.zone.parse(params[:old_start].to_s).try(:to_date) || @ranges.sort.first, Date.today].max
		old_end = Time.zone.parse(params[:old_end].to_s).try(:to_date) || @ranges.sort.last
		ids = @operator_assignment.rosterings.where("scheduled_on BETWEEN ? AND ?", old_start, old_end.end_of_week).map(&:id)
		if @ranges.sort.last > Date.yesterday && @operator_assignment.update_rostering_by_ranges!(@ranges, params[:rostering][:shift_id], old_start, old_end)
			rosterings, schedules = @operator_assignment.rosterings.where("scheduled_on BETWEEN ? AND ?", old_start, old_end.end_of_week), []
			rosterings.group_by(&:shift_id).each do |shift_id, week_rosterings|
	    	active_dates, _start = week_rosterings.map(&:scheduled_on).sort, week_rosterings.map(&:scheduled_on).min
				active_dates.each_with_index do |date, index|
					unless date + 1.day == active_dates[index + 1]
						rostering = week_rosterings.detect{|r| r.scheduled_on == _start} || rostering
						schedules << {id: rostering.id, calendarId: rostering.shift_id.to_s, title: @operator_assignment.try(:operator).try(:name_and_privilege_group), category: @operator_assignment.try(:operator).try(:name_and_privilege_group), start: _start, end: date, isReadOnly: (Date.today > date)}
						_start = active_dates[index + 1]
					end
				end
			end
    	respond_to do |format|
	      format.json {render json: {message: "Suceessfully Updated", group_id: @group.id, rostering: schedules, ids: ids}, status: 200 }
	    end
    else
			respond_to do |format|
	      format.json {render json: {message: @operator_assignment.errors.full_messages.uniq.try(:join, ', '), group_id: @group.id}, status: :unprocessable_entity }
	    end
	  end
	end

	def destroy
		if @operator_assignment.delete_rostering_by_ranges!(@ranges, params[:rostering][:shift_id])
    	respond_to do |format|
	      format.json {render json: {message: "Suceessfully Deleted", group_id: @group.id}, status: 200 }
	    end
    else
			respond_to do |format|
	      format.json {render json: {message: @operator_assignment.errors.full_messages.uniq.try(:join, ', '), group_id: @group.id}, status: :unprocessable_entity }
	    end
	  end
	end

	def work_allocation_submit
		@assigned_count = 0
	    operator_assignment = Ct::OperatorAssignment.find_by_id(params[:rostering][:operator_id])
	    operator = operator_assignment.try(:operator)
	  	if params[:rostering][:task_list].present? && operator.present?
	      	params[:rostering][:task_list].each do |list, task_set|
		        selected_tasks = Ct::Task.where(id: task_set.map{|k,v| k[:id]})
		        selected_tasks.each { |t|
		          t.update_attributes({operator_id: operator.try(:id), status: Ct::Task::ASSIGNED})
		          @assigned_count += 1
		        }
		  end
	    end
    	message = "Assigned #{@assigned_count} tasks to #{operator.name}" if operator.present?
    	respond_to do |format|
	      format.json {render json: {message: message}, status: 200 }
	    end
	end

	private

	def get_ranges
		@operator_assignment = @group.operator_assignments.find_by_id(params[:rostering].try(:[], :operator_assignment_id))
    @ranges = ((Time.zone.parse(params[:start].try(:[], :_date).to_s).try(:to_date).presence || Date.today.beginning_of_week)..(Time.zone.parse(params[:end].try(:[], :_date).to_s).try(:to_date).presence || Date.today.end_of_week)).to_a
	end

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

		if @group.blank?
			flash[:error] = "Group not Assigned/Invalid Group"
	  	redirect_to (action_name == "index" ? ct_dashboard_path : ct_rosterings_path)
	  end
	end
end