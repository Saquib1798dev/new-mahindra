class CtController < Ct::BaseController
  # filter_access_to :ct_head_dashboard
  # filter_access_to :supervisor_dashboard
  # filter_access_to :operator_dashboard
  # filter_access_to :ct_account_manager_dashboard
  # filter_access_to :ct_head_dashboard_v2
  # filter_access_to :supervisor_dashboard_v2
  # filter_access_to :operator_dashboard_v2
  # filter_access_to :reports
  # filter_access_to :settings

  def index
    dashboard
  end

  def dashboard
    if has_privilege?(:ct_head_v2)
      redirect_to ct_ct_head_dashboard_v2_path
    elsif has_privilege?(:ct_head)
      redirect_to ct_ct_head_dashboard_path
    elsif has_privilege?(:ct_supervisor_v2)
      redirect_to ct_supervisor_dashboard_v2_path
    elsif has_privilege?(:ct_supervisor)
      redirect_to ct_supervisor_dashboard_path
    elsif has_privilege?(:ct_operator_v2)
      redirect_to ct_operator_dashboard_v2_path
    elsif has_privilege?(:ct_operator)
      redirect_to ct_operator_dashboard_path
    elsif has_privilege?(:ct_account_manager_v2)
      redirect_to ct_ct_account_manager_dashboard_path
    end      
  end

  def login
    render layout: false
  end

  def logout
    operator_assignment = Ct::OperatorAssignment.find_by_operator_id(params[:operator_id])
    operator = operator_assignment.try(:operator)
    return unless operator.present?
    shift = operator_assignment.try(:shift)
    if shift.present?
      start_time, end_time = shift.try(:earliest_start_and_end, Time.now)
    elsif operator_assignment.try(:rosterings).present?
      rostering = operator_assignment.try(:rosterings).try(:last)
      shift = rostering.try(:shift)
      start_time, end_time = shift.try(:earliest_start_and_end, rostering.try(:scheduled_on).try(:to_datetime))
    end
    closed_task_count = start_time.present? ? Ct::Task.where(operator_id: operator.id).where("closed_at >= ? ", start_time).size : 0
    pending_tasks = Ct::Task.where(operator_id: operator.id, status: Ct::Task::ASSIGNED)
    pending_count = pending_tasks.size
    pending_tasks.map{ |task| task.update_attributes(status: Ct::Task::OPEN, operator_id: nil) }
    OperatorLogoutDetail.create(operator_id: operator.id, logout_time: Time.now, pending_task_count: pending_count, closed_task_count: closed_task_count,
                                group_id: operator_assignment.try(:group_id), shift_id: operator_assignment.try(:shift).try(:id))
    if params["from_react"].to_s =="true"
      respond_to do |format|
        format.json {render json: {}, status: 200 }
      end
    elsif params["from_ruby"].to_s == "true"
      redirect_to request.referrer
    else
      redirect_to logout_path
    end
  end

  def ct_head_dashboard
    shifts_in_order = Ct::Shift.in_order(current_company.id)
    selected_shift = shifts_in_order.find { |s| s.first.id.to_s == params[:shift_id].to_s } if params[:shift_id].present?
    selected_shift = shifts_in_order.first if selected_shift.blank?
    @shifts = shifts_in_order.map(&:first)
    @shift, @start_time, @end_time = selected_shift

    respond_to do |format|
      format.html
      format.js {
        fetch_data_for_ct_head_dashboard
      }
    end
  end 

  def supervisor_dashboard
    setup_supervisor_dashboard_shift_group_dropdown
    @group_by = params[:group_by].present? && params[:group_by].eql?('transporter') ? 'transporter' : 'customer'

    respond_to do |format|
      format.html
      format.js {
        fetch_data_for_supervisor_dashboard
      }
    end
  end

  def supervisor_assignment_dashboard
    setup_supervisor_dashboard_shift_group_dropdown

    respond_to do |format|
      format.html
      format.js {
        fetch_data_for_supervisor_assignment_dashboard
      }
    end
  end

  def supervisor_operators_dashboard
    setup_supervisor_dashboard_shift_group_dropdown

    respond_to do |format|
      format.html
      format.js {
        fetch_data_for_supervisor_operators_dashboard
      }
    end
  end

   def account_manager_operators_dashboard
    setup_account_manager_dashboard_shift_group_dropdown
    if @shift_groups.present?
      @shift_group =  @shift.try(:id).to_s + "_" + @group.try(:id).to_s
      fetch_data_for_supervisor_operators_dashboard
      if params["from_react"].to_s =="true"
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), group_id: @group.try(:id), shift_group: @shift_group, data_list: @data_list}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    else
      render layout: "application_react"
    end
  end

  def operator_dashboard
    respond_to do |format|
      format.html
      format.js {
        fetch_data_for_operator_dashboard
      }
    end
  end

  def settings
  end

  def reports
  end

  def end_of_shift
    @shift_with_groups = Ct::SupervisorAssignment.where(user_id: current_user.id).map { |sa| [sa.shift_id, sa.group_id] }.group_by(&:first)

    if params[:shift_id].present?
      @shift = Ct::Shift.where(company_id: current_company.id).find(params[:shift_id])
      _c_open_cnt, _c_assigned_cnt, _c_inprogress_cnt, _c_closed_cnt,
      _c_open_mins, _c_assigned_mins, _c_inprogress_mins, _c_closed_mins, tasks =
        Ct::Task.fetch_task_stats(group_id: @shift_with_groups[@shift.try(:id)].map(&:last),
                                  shift_id: @shift.try(:id),
                                  status: [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS])
      tasks.each { |task| task.unassign! }
      redirect_to logout_path
    else
      @data_list = []
      @shift_with_groups.keys.each do |shift_id|
        _c_open_cnt, _c_assigned_cnt, _c_inprogress_cnt, _c_closed_cnt,
        _c_open_mins, _c_assigned_mins, _c_inprogress_mins, _c_closed_mins =
          Ct::Task.fetch_task_stats(group_id: @shift_with_groups[shift_id].map(&:last),
                                    shift_id: shift_id,
                                    status: [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS])
        @data_list << {
          shift: Ct::Shift.find(shift_id),
          assigned_tasks: _c_assigned_cnt,
          in_progress_tasks: _c_inprogress_cnt
        }
      end

      if @data_list.inject(0) { |total, data| total + data[:assigned_tasks] + data[:in_progress_tasks] }.zero?
        redirect_to logout_path
      end
    end
  end

  def ct_head_dashboard_v2
    date = (params[:date].present? ?  (params[:date].to_date == Date.today ? Time.current : params[:date].to_date.beginning_of_day)  :  Time.current)
    shifts_in_order = Ct::Shift.in_order_new(current_company.id, date)
    selected_shift = shifts_in_order.find { |s| s.first.id.to_s == params[:shift_id].to_s } if params[:shift_id].present?
    selected_shift = shifts_in_order.first if selected_shift.blank?
    @shifts = shifts_in_order.map(&:first)
    @shift, @start_time, @end_time = selected_shift
    @data_list = fetch_data_for_ct_head_dashboard_v2
    if params["from_react"].to_s =="true"
      respond_to do |format|
        format.json {render json: {shift_id: @shift.try(:id), data_list: @data_list, date: date, start_time: @start_time, end_time: @end_time}, status: 200 }
      end
    else
      render layout: "application_react"
    end
  end  

  def supervisor_dashboard_v2 
    @groups = Ct::Group.where(active: true, company_id: current_company.id).joins(:supervisor_assignments).where(ct_supervisor_assignments: { user_id: current_user.id }) 
    if @groups.present?
      date = (params[:date].present? ?  (params[:date].to_date == Date.today ? Time.current : params[:date].to_date.beginning_of_day)  :  Time.current)
      shifts_in_order = Ct::Shift.in_order_new(current_company.id, date)
      selected_shift = shifts_in_order.find { |s| s.first.id.to_s == params[:shift_id].to_s } if params[:shift_id].present?
      selected_shift = shifts_in_order.first if selected_shift.blank?
      @shifts = shifts_in_order.map(&:first)
      @shift, @start_time, @end_time = selected_shift
      @data_list = fetch_data_for_supervisor_dashboard_v2
      if params["from_react"].to_s =="true"
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), data_list: @data_list, date: date, start_time: @start_time, end_time: @end_time}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    end
  end

  def ct_account_manager_dashboard
    @groups = Ct::Group.where(active: true, company_id: current_company.id, account_manager_id: current_user.id)
    if @groups.present?
      date = (params[:date].present? ?  (params[:date].to_date == Date.today ? Time.current : params[:date].to_date.beginning_of_day)  :  Time.current)
      shifts_in_order = Ct::Shift.in_order_new(current_company.id, date)
      selected_shift = shifts_in_order.find { |s| s.first.id.to_s == params[:shift_id].to_s } if params[:shift_id].present?
      selected_shift = shifts_in_order.first if selected_shift.blank?
      @shifts = shifts_in_order.map(&:first)
      @shift, @start_time, @end_time = selected_shift
      @data_list = fetch_data_for_ct_account_manager_dashboard
      if params["from_react"].to_s =="true"
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), data_list: @data_list, date: date, start_time: @start_time, end_time: @end_time}, status: 200 }
        end
      else  
        render layout: "application_react"
      end
    end
  end 

  def operator_dashboard_v2
    fetch_data_for_operator_dashboard_new
    
    render layout: "application_react"
  end

  def supervisor_work_reallocation
    setup_supervisor_work_allocation_dropdown
    if @shift_groups.present?
      @all_operators = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).map{|c| {label: "#{c.try(:operator).try(:name)} (#{c.try(:group).try(:name)})", value: c.id}}
      if params["from_react"].to_s =="true"
        customers = @customers.map{|c| {label: c.name, value: c.id}}.push({label: "Select All", value: "nil"})
        operators = @operator_assignments.map{|c| {label: c.try(:operator).try(:name), value: c.id}}.presence || []
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), group_id: @group.try(:id), customer_id: @customer.try(:id), vendor_id: @vendor.try(:id), from_operator: @operator.try(:id),
                                     customers: customers, operators: operators, all_operators: @all_operators}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    end
  end  

  def account_manager_work_reallocation
    setup_account_manager_work_allocation_dropdown
    if @groups.present?
      @all_operators = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).map{|c| {label: "#{c.try(:operator).try(:name)} (#{c.try(:group).try(:name)})", value: c.id}}
      if params["from_react"].to_s =="true"
        customers = @customers.map{|c| {label: c.name, value: c.id}}.push({label: "Select All", value: "nil"})
        operators = @operator_assignments.map{|c| {label: c.try(:operator).try(:name), value: c.id}}.presence || []
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), group_id: @group.try(:id), customer_id: @customer.try(:id), vendor_id: @vendor.try(:id), from_operator: @operator.try(:id),
                                     customers: customers, operators: operators, all_operators: @all_operators}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    end
  end

  def supervisor_work_allocation
    setup_supervisor_work_allocation_dropdown
    if @shift_groups.present?
      @all_operators = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).map{|c| {label: "#{c.try(:operator).try(:name)} (#{c.try(:group).try(:name)})", value: c.id}}
      if params["from_react"].to_s =="true"
        customers = @customers.map{|c| {label: c.name, value: c.id}}.push({label: "Select All", value: "nil"})
        operators = @operator_assignments.map{|c| {label: c.try(:operator).try(:name), value: c.id}}.presence || []
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), group_id: @group.try(:id), customer_id: @customer.try(:id), vendor_id: @vendor.try(:id), operator: @operator.try(:id),
                                     customers: customers, operators: operators, all_operators: @all_operators}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    end
  end

  def setup_supervisor_work_allocation_dropdown 
    @shift_groups = Ct::SupervisorAssignment.where(user_id: current_user.id).map { |sa|
      [sa.shift, sa.group].flatten
    }
    if @shift_groups.present?
      @shifts = @shift_groups.map(&:first).uniq
      @groups = @shift_groups.map(&:last).uniq 
      @shift =  @shifts.find{ |s| s.id.to_s == params[:shift_id]}.presence || @shifts.first
      @group = @groups.find{ |s| s.id.to_s == params[:group_id]}.presence || @groups.first
      @customers = Company.where(id: @group.all_customers_list)
      @customer = params[:customer_id].present? ? @customers.find{ |s| s.id.to_s == params[:customer_id]} : Company.find_by_id(@group.try(:customers_list).try(:first))
      @vendor = Company.find_by_id(params[:vendor_id]).presence || nil
      @vendors = Company.where(id: @group.try(:vendors_list))
      @operator_assignments = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      @operator = @operator_assignments.find_by_id(params[:from_operator]).presence || @operator_assignments.detect{|o| o.customers_list.include?(@customer.try(:id).to_s)}.presence || @operator_assignments.first
    end
  end

  def account_manager_work_allocation
    setup_account_manager_work_allocation_dropdown
    if @groups.present?
      @all_operators = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).map{|c| {label: "#{c.try(:operator).try(:name)} (#{c.try(:group).try(:name)})", value: c.id}}
      if params["from_react"].to_s =="true"
        customers = @customers.map{|c| {label: c.name, value: c.id}}.push({label: "Select All", value: "nil"})
        operators = @operator_assignments.map{|c| {label: c.try(:operator).try(:name), value: c.id}}.presence || []
        respond_to do |format|
          format.json {render json: {shift_id: @shift.try(:id), group_id: @group.try(:id), customer_id: @customer.try(:id), vendor_id: @vendor.try(:id), operator: @operator.try(:id),
                                     customers: customers, operators: operators, all_operators: @all_operators}, status: 200 }
        end
      else
        render layout: "application_react"
      end
    end
  end

  def setup_account_manager_work_allocation_dropdown 
    @groups = Ct::Group.where(account_manager_id: current_user.id)
    if @groups.present?
      shifts_in_order = Ct::Shift.in_order(current_company.id)
      @shifts = shifts_in_order.map(&:first)
      @shift =  @shifts.find{ |s| s.id.to_s == params[:shift_id]}.presence || @shifts.first
      @group = @groups.find{ |s| s.id.to_s == params[:group_id]}.presence || @groups.first
      @customers = Company.where(id: @group.try(:customers_list))
      @customer = params[:customer_id].present? ? @customers.find{ |s| s.id.to_s == params[:customer_id]} : Company.find_by_id(@group.try(:customers_list).try(:first))
      @vendor = Company.find_by_id(params[:vendor_id]).presence || nil
      @vendors = Company.where(id: @group.try(:vendors_list))
      @operator_assignments = Ct::OperatorAssignment.joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      @operator = @operator_assignments.find_by_id(params[:from_operator]).presence || @operator_assignments.detect{|o| o.customers_list.include?(@customer.try(:id).to_s)}.presence || @operator_assignments.first
    end
  end

  def fetch_tasks_for_work_allocation
    @locations, @vendors = []
    @group = Ct::Group.find_by_id(params[:group_id])
    @shift = Ct::Shift.find_by_id(params[:shift_id])
    @start_time, @end_time = @shift.earliest_start_and_end(Time.current) 
    @customer_id = Company.find_by_id(params[:customer]).try(:id)
    @vendor_id = Company.find_by_id(params[:vendor]).try(:id)
    @operator_assignment = Ct::OperatorAssignment.find_by_id(params[:from_operator]) if params[:from_operator].present?
    fetch_data_for_work_allocation_dashboard
    if params[:criteria_need].to_s == "true"
      respond_to do |format|
          format.json {render json: {task_list: @data_list, vendors: @vendors, locations: @locations}, status: 200 }
      end
    else
      respond_to do |format|
        format.json {render json: {task_list: @data_list}, status: 200 }
      end
    end
  end


  def fetch_data_for_work_allocation_dashboard
    @data_list = []
    status = params[:from_operator].present? ? Ct::Task::ASSIGNED : Ct::Task::OPEN
    return @data_list if params[:from_operator].present? && @operator_assignment.blank?
    @start_time, @end_time = [nil, Time.now] if status == Ct::Task::ASSIGNED 
    tasks = Ct::Task.fetch_tasks_new(group_id: @group.try(:id),
                                 shift_id: @shift.try(:id),
                                 status: status,
                                 start_time: @start_time,
                                 customer_id: @customer_id,
                                 transporter_id: @vendor_id,
                                 operator_id: @operator_assignment.try(:operator).try(:id),
                                 location_id: params[:location_id].to_i.zero? ? nil : params[:location_id].try(:to_i),
                                 end_time: @end_time).all
    if params[:criteria_need].to_s == "true"
      @locations = tasks.uniq(&:location_id).all.map{|t| t.location_id.blank? ? [nil] : {label: t.try(:location).try(:name), value: t.try(:location_id)}}.flatten.compact.unshift({label: "Select All", value: "nil"})
      @vendors = tasks.uniq(&:transporter_id).all.map{|t| t.transporter_id.blank? ? [nil] : {label: t.try(:transporter).try(:name), value: t.try(:transporter_id)}}.flatten.compact.unshift({label: "Select All", value: "nil"})
    end
    tasks.compact.sort_by(&:start_no_earlier_than).first(params[:limit].to_i.zero? ? 50 : params[:limit].try(:to_i)).each do |task|
        data = {}
        data[:id] = task.id
        data[:task_date] = task.start_no_earlier_than.to_date
        data[:vehicle] = task.trackable_type == "Manifest" ? task.trackable.vehicle_number : (task.trackable.respond_to?(:challan) ? task.trackable.try(:challan).try(:vehicle_number) : '')
        data[:trailer] = task.trackable.respond_to?(:number) ? task.trackable.number : task.trackable.name
        data[:sub_task_count] = task.try(:sub_tasks).count
        data[:dispatch_date] = task.trackable.respond_to?(:dispatch_time) ? task.trackable.try(:dispatch_time).try(:to_date) : ''
        data[:eta] = task.eta.try(:to_date)
        data[:customer] = task.customer.try(:name).presence || ''
        data[:transporter] = task.transporter.try(:name).presence || ''
        data[:location] = task.location.try(:name).presence || ''
        @data_list << data
    end
    @data_list
  end

  protected

   def fetch_data_for_operator_dashboard_new
    @data_list = []
    shifts = Ct::Shift.current_valid_shifts(current_company.id, Time.now)
    @shift = Ct::OperatorAssignment.where(operator_id: current_user.id).try(:last).try(:shift)
    @operator_assignment = Ct::OperatorAssignment.where(operator_id: current_user.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).try(:last)
    @start_time, @end_time = @shift.present? ? @shift.start_and_end_enclosing(Time.now) : shifts.first.try(:last, 2)
    @group = @operator_assignment.present? ? @operator_assignment.group : Ct::OperatorAssignment.find_by_operator_id(current_user.id).try(:group)
    @account_manager = @group.try(:account_manager) if @group.present?

    @supervisor = if @shift.present? && @group.present?
                    supervisor_assignment = Ct::SupervisorAssignment.find_by_shift_id_and_group_id(@shift.try(:id), @group.try(:id))
                    supervisor_assignment.user if supervisor_assignment.present?
                  end
    @total_tasks, @completed_tasks, @assigned_tasks, @unassigned_count, @perc_remaining, @assigned_tasks_open,
    @tasks = 
        Ct::Task.fetch_task_stats_new(operator_id: current_user.id,
                                      start_time: @start_time,
                                      end_time: @end_time)
    @in_progress_tasks = @tasks.select { |t| t.status.eql?(Ct::Task::IN_PROGRESS) }.size
    @data_list = []
    return if !shifts.map(&:first).include?(@shift) && @tasks.size == 0

    @tasks.group_by(&:customer_id).each do |customer_id, transporter_tasks|
      transporter_tasks.group_by(&:task_type_id).each do |task_type_id, type_tasks|
        data = {}
        _total_cnt = type_tasks.count
        _open_cnt = type_tasks.select { |t| t.status == Ct::Task::OPEN }.count
        _assigned_cnt = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.count
        _inprogress_cnt = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.count
        _closed_cnt = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.count
        _perc_completed = _closed_cnt * 100/ _total_cnt if _total_cnt > 0
        _total_mins = type_tasks.map(&:sam).sum
        _open_mins = type_tasks.select { |t| t.status == Ct::Task::OPEN }.map(&:sam).sum
        _assigned_mins = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.map(&:sam).sum
        _inprogress_mins = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.map(&:sam).sum
        _closed_mins = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.map(&:sam).sum
        data[:total_trips_count] = type_tasks.map(&:trackable).map(&:id).try(:uniq).try(:count)
        data[:total_count] = _total_cnt
        data[:transporter] = Company.find_by_id(customer_id)
        data[:customer_name] = data[:transporter].try(:name)
        data[:task_type] = Ct::TaskType.find_by_id(task_type_id)
        data[:assigned_tasks] = _assigned_cnt
        data[:assigned_hours] = _assigned_mins
        data[:in_progress_tasks] = _inprogress_cnt
        data[:in_progress_hours] = _inprogress_mins
        data[:completed_tasks] = _closed_cnt
        data[:perc_completed] = _perc_completed
        data[:completed_hours] = _closed_mins
        data[:customer_id] = customer_id
        data[:_tasks_details] = "Total: #{_total_cnt} (#{_total_mins}), Open: #{_open_cnt} (#{_open_mins}), Assigned: #{_assigned_cnt} (#{_assigned_mins}), In-progress: #{_inprogress_cnt} (#{_inprogress_mins}), Closed: #{_closed_cnt} (#{_closed_mins})"
        @data_list << data
      end
    end
    return  @data_list
  end

  def fetch_data_for_ct_account_manager_dashboard
    @data_list = []
    Ct::Group.where(active: true, company_id: current_company.id, account_manager_id: current_user.id).order("name").each do |group|
      customers_list = group.all_customers_list.presence || [nil]
      customers_list.each do |customer_id|
        data = {}
        data[:customer_name] = Company.find_by_id(customer_id).try(:name)
        data[:group_name] = group.name
        data[:group] = group
        data[:customer_id] = customer_id
        operator_assignments = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
        data[:operators_count] =  operator_assignments.select{|o| o.customers_list.include?(customer_id)}.count
        data[:all_count], data[:completed_count], data[:remaining_count], data[:unassigned_count], data[:perc_remaining], data[:assigned_remaining_count] =
          Ct::Task.fetch_task_stats_new(group_id: group.id,
                                    shift_id: @shift.try(:id),
                                    customer_id: customer_id,
                                    start_time: @start_time,
                                    end_time: @end_time)
        @data_list << data
      end
    end
    @data_list
  end

  def fetch_data_for_supervisor_dashboard_v2
    @data_list = []
    Ct::Group.where(active: true, company_id: current_company.id).joins(:supervisor_assignments).where(ct_supervisor_assignments: { user_id: current_user.id }).uniq.order("name").each do |group|
      data = {}
      data[:group_name] = group.name
      data[:group] = group
      data[:shift] = @shift
      data[:start_time] = @start_time
      data[:end_time] = @end_time
      data[:account_manager_name] = group.account_manager.try(:name)
      operator_assignments = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      data[:operators_count] = operator_assignments.count
      data[:all_count], data[:completed_count], data[:remaining_count], data[:unassigned_count], data[:perc_remaining], data[:assigned_remaining_count], tasks =
        Ct::Task.fetch_task_stats_new(group_id: group.id,
                                        shift_id: @shift.try(:id),
                                        start_time: @start_time,
                                        end_time: @end_time)
     data[:group_list] = fetch_group_task_list(group)
     @data_list << data
    end
    @data_list
  end

  def fetch_group_task_list(group)
    @group_list =[]
    customers_list = group.all_customers_list.presence || [nil]
    customers_list.each do |customer_id|
      data = {}
      data[:customer_name] = Company.find_by_id(customer_id).try(:name)
      data[:group_name] = group.name
      operator_assignments = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      data[:operators_count] =  operator_assignments.select{|o| o.customers_list.include?(customer_id)}.count
      data[:all_count], data[:completed_count], data[:remaining_count], data[:unassigned_count], data[:perc_remaining], data[:assigned_remaining_count] =
        Ct::Task.fetch_task_stats_new(group_id: group.id,
                                  shift_id: @shift.try(:id),
                                  customer_id: customer_id,
                                  start_time: @start_time,
                                  end_time: @end_time)
      @group_list << data
    end
    @group_list
  end

  def fetch_data_for_ct_head_dashboard_v2
    @data_list = []
    Ct::Group.where(active: true, company_id: current_company.id).order("name").each do |group|
      data = {}
      data[:group_name] = group.name
      data[:group] = group
      data[:supervisor_name] = Ct::SupervisorAssignment.find_by_shift_id_and_group_id(@shift.try(:id), group.id).try(:user).try(:name)
      data[:account_manager_name] = group.account_manager.try(:name)
      operator_assignments = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      data[:operators_count] =  operator_assignments.count
      data[:all_count], data[:completed_count], data[:remaining_count], data[:unassigned_count], data[:perc_remaining], data[:assigned_remaining_count] =
        Ct::Task.fetch_task_stats_new(group_id: group.id,
                                  shift_id: @shift.try(:id),
                                  start_time: @start_time,
                                  end_time: @end_time)
      @data_list << data
    end
    @data_list
  end

  def fetch_data_for_ct_head_dashboard
    @data_list = []
    Ct::Group.where(active: true, company_id: current_company.id).order("name").each do |group|
      data = {}
      data[:group_name] = group.name
      data[:supervisor_name] = Ct::SupervisorAssignment.find_by_shift_id_and_group_id(@shift.try(:id), group.id).try(:user).try(:name)
      data[:account_manager_name] = group.account_manager.try(:name)
      operator_assignments = Ct::OperatorAssignment.where(group_id: group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
      data[:operators] = operator_assignments.count
      _open_cnt, _assigned_cnt, _inprogress_cnt, _closed_cnt,
      _open_mins, _assigned_mins, _inprogress_mins, _closed_mins =
        Ct::Task.fetch_task_stats(group_id: group.id,
                                  shift_id: @shift.try(:id),
                                  start_time: @start_time,
                                  end_time: @end_time)

      data[:open_tasks] = _open_cnt + _assigned_cnt
      data[:assigned_tasks] = _assigned_cnt
      data[:in_progress_tasks] = _inprogress_cnt
      data[:open_tasks_mins] = _open_mins
      data[:fraction_complete] = _closed_mins.to_f / (_open_mins + _assigned_mins + _inprogress_mins + _closed_mins) if (_open_mins + _assigned_mins + _inprogress_mins + _closed_mins) > 0
      data[:shift_duration] = (@end_time.present? && @start_time.present?) ? (@end_time - @start_time)/60 : 0
      data[:_tasks_details] = "Open: #{_open_cnt} (#{_open_mins}), Assigned: #{_assigned_cnt} (#{_assigned_mins}), In-progress: #{_inprogress_cnt} (#{_inprogress_mins}), Closed: #{_closed_cnt} (#{_closed_mins})"
      @data_list << data
    end
    @data_list
  end

  def setup_supervisor_dashboard_shift_group_dropdown
    @shift_groups = Ct::SupervisorAssignment.where(user_id: current_user.id).map { |sa|
      [sa.shift, sa.shift.earliest_start_and_end(Time.current), sa.group].flatten
    }
    @shift, @start_time, @end_time, @group = params[:shift_group].present? &&
      params[:shift_group].match(/(\d+)_(\d+)/) &&
      @shift_groups.find { |sg| sg.first.id.to_s == $1 && sg.last.id.to_s == $2 } ||
      @shift_groups.sort_by { |s| s[1] }.first
  end

  def setup_account_manager_dashboard_shift_group_dropdown
    @groups = Ct::Group.where(account_manager_id: current_user.id)
    @shift_groups = Ct::Group.where(account_manager_id: current_user.id).map(&:operator_assignments).flatten.select{|o| o.shift.present?}.flatten.map { |sa|
      [sa.shift, sa.shift.try(:earliest_start_and_end, Time.current), sa.group].flatten
    }.uniq
    @shift, @start_time, @end_time, @group = params[:shift_group].present? &&
      params[:shift_group].match(/(\d+)_(\d+)/) &&
      @shift_groups.find { |sg| sg.first.id.to_s == $1 && sg.last.id.to_s == $2 } ||
      @shift_groups.first
  end

  def fetch_data_for_supervisor_dashboard
    _c_open_cnt, _c_assigned_cnt, _c_inprogress_cnt, _c_closed_cnt,
    _c_open_mins, _c_assigned_mins, _c_inprogress_mins, _c_closed_mins,
    tasks = Ct::Task.fetch_task_stats(group_id: @group.try(:id),
                                      shift_id: @shift.try(:id),
                                      start_time: @start_time,
                                      end_time: @end_time)

    @data_list = []
    tasks_by_companies = @group_by.eql?('customer') ? tasks.group_by(&:customer_id) : tasks.group_by(&:transporter_id)
    tasks_by_companies.each do |company_id, customer_tasks|
      customer_tasks.group_by(&:task_type).each do |task_type_id, type_tasks|
        data = {}
        company = Company.find_by_id(company_id) if company_id.present?
        task_type = Ct::TaskType.find_by_id(task_type_id)
        data[:company] = company.try(:name) || ''
        if @group_by.eql?('customer')
           data[:customer_id] = company.try(:id)
        else
          data[:transporter_id] = company.try(:id)
        end
        data[:task_type] = task_type.try(:name) || ''
        data[:task_type_id] = task_type.id

        _total_cnt = type_tasks.count
        _open_cnt = type_tasks.select { |t| t.status == Ct::Task::OPEN }.count
        _assigned_cnt = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.count
        _inprogress_cnt = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.count
        _closed_cnt = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.count
        _total_mins = type_tasks.map(&:sam).sum
        _open_mins = type_tasks.select { |t| t.status == Ct::Task::OPEN }.map(&:sam).sum
        _assigned_mins = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.map(&:sam).sum
        _inprogress_mins = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.map(&:sam).sum
        _closed_mins = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.map(&:sam).sum

        data[:tasks_total] = _total_cnt
        data[:tasks_open] = _open_cnt
        data[:tasks_inprogress_percent] = _inprogress_mins.to_f / _total_mins
        data[:tasks_complete_percent] = _closed_mins.to_f / _total_mins
        data[:hours_open] = _open_mins + _assigned_mins + _inprogress_mins
        data[:hours_unassigned] = _open_mins
        data[:hours_assigned_percentage] = (_assigned_mins + _inprogress_mins + _closed_mins).to_f / _total_mins

        data[:_tasks_details] = "Total: #{_total_cnt} (#{_total_mins}), Open: #{_open_cnt} (#{_open_mins}), Assigned: #{_assigned_cnt} (#{_assigned_mins}), In-progress: #{_inprogress_cnt} (#{_inprogress_mins}), Closed: #{_closed_cnt} (#{_closed_mins})"

        @data_list << data
      end
    end

    @data_list << {
      company: '',
      task_type: '',
      task_type_id: nil,
      tasks_total: tasks.count,
      tasks_open: _c_open_cnt,
      tasks_inprogress_percent: _c_inprogress_mins.to_f / (_c_open_mins + _c_assigned_mins + _c_inprogress_mins + _c_closed_mins),
      tasks_complete_percent: _c_closed_mins.to_f / (_c_open_mins + _c_assigned_mins + _c_inprogress_mins + _c_closed_mins),
      hours_open: _c_open_mins + _c_assigned_mins + _c_inprogress_mins,
      hours_unassigned: _c_open_mins,
      hours_assigned_percentage: (_c_assigned_mins + _c_inprogress_mins + _c_closed_mins).to_f / (_c_open_mins + _c_assigned_mins + _c_inprogress_mins + _c_closed_mins)
    } if @data_list.size.nonzero?
  end 
   
  def fetch_data_for_supervisor_assignment_dashboard
    tasks = Ct::Task.fetch_tasks(group_id: @group.try(:id),
                                 shift_id: @shift.try(:id),
                                 status: Ct::Task::OPEN,
                                 start_time: @start_time,
                                 end_time: @end_time)

    @data_list = []
    tasks.group_by(&:customer_id).each do |customer_id, customer_tasks|
      customer_tasks.group_by(&:transporter_id).each do |transporter_id, transporter_tasks|
        transporter_tasks.group_by(&:task_type_id).each do |task_type_id, task_type_tasks|
          task_type_tasks.group_by(&:task_priority).each do |priority, priority_tasks|
            data = {}
            customer = Company.find_by_id(customer_id)
            transporter = Company.find_by_id(transporter_id)
            task_type = Ct::TaskType.find_by_id(task_type_id)
            data[:tasks_selector] = "#{customer.try(:id)}_#{transporter.try(:id)}_#{task_type.try(:id)}_#{priority}"
            data[:customer] = customer.try(:name) || ''
            data[:transporter] = transporter.try(:name) || ''
            data[:customer_id] = customer.try(:id)
            data[:transporter_id] = transporter.try(:id)
            data[:task_type] = task_type.try(:name) || ''
            data[:task_type_id] = task_type.try(:id)
            data[:priority] = priority
            data[:tasks_total] = priority_tasks.count
            data[:tasks_hours] = priority_tasks.map(&:sam).sum

            @data_list << data
          end
        end
      end
    end
  end

  def fetch_data_for_supervisor_operators_dashboard
    @data_list = []
    operator_assignments = Ct::OperatorAssignment.where(group_id: @group.try(:id)).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id))
    operator_assignments.includes(:operator).each do |operator_assignment|
      data = {}
      operator = operator_assignment.try(:operator)
      if operator.present?
        data[:operator] = operator
        data[:account_manager] = operator_assignment.try(:account_manager) 

        _open_cnt, _assigned_cnt, _inprogress_cnt, _closed_cnt,
        _open_mins, _assigned_mins, _inprogress_mins, _closed_mins =
          if Time.current.between?(@start_time, @end_time)
            Ct::Task.fetch_task_stats(shift_id: @shift.try(:id),
                                      operator_id: operator.id,
                                      start_time: @start_time,
                                      end_time: @end_time)
          else
            Ct::Task.fetch_task_stats(operator_id: operator.id,
                                      status: [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS])
          end

        data[:tasks_assigned] = _assigned_cnt
        data[:tasks_in_progress] = _inprogress_cnt
        data[:tasks_complete] = _closed_cnt
        data[:hours_assigned] = _assigned_mins
        data[:hours_remaining] = _inprogress_mins + _assigned_mins
        data[:complete_percentage] = (_assigned_mins + _inprogress_mins + _closed_mins > 0) ? (_closed_mins.to_f / (_assigned_mins + _inprogress_mins + _closed_mins)) : 0
        data[:_tasks_details] = "Open: #{_open_cnt} (#{_open_mins}), Assigned: #{_assigned_cnt} (#{_assigned_mins}), In-progress: #{_inprogress_cnt} (#{_inprogress_mins}), Closed: #{_closed_cnt} (#{_closed_mins})"
      end
      @data_list << data
    end
    @data_list
  end

  def fetch_data_for_operator_dashboard
    current_shift = Ct::Shift.in_order(current_company.id).first
    @shift, @start_time, @end_time = current_shift
    @operator_assignment = Ct::OperatorAssignment.where(operator_id: current_user.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).last
    # @operator_assignment = Ct::OperatorAssignment.find_by_shift_id_and_operator_id(@shift.try(:id), current_user.id)
    @group = @operator_assignment.group if @operator_assignment.present?
    @account_manager = @group.try(:account_manager) if @group.present?

    @supervisor = if @shift.present? && @group.present?
                    supervisor_assignment = Ct::SupervisorAssignment.find_by_shift_id_and_group_id(@shift.try(:id), @group.try(:id))
                    supervisor_assignment.user if supervisor_assignment.present?
                  end

    _c_open_cnt, _c_assigned_cnt, _c_inprogress_cnt, _c_closed_cnt,
    _c_open_mins, _c_assigned_mins, _c_inprogress_mins, _c_closed_mins,
    tasks =
      if @operator_assignment.present?
        Ct::Task.fetch_task_stats(group_id: @group.try(:id),
                                  shift_id: @shift.try(:id),
                                  operator_id: current_user.id,
                                  start_time: @start_time,
                                  end_time: Time.current)
      else
        Ct::Task.fetch_task_stats(operator_id: current_user.id,
                                  status: [Ct::Task::ASSIGNED, Ct::Task::IN_PROGRESS])
      end
    @total_tasks = _c_open_cnt + _c_assigned_cnt + _c_inprogress_cnt + _c_closed_cnt
    @total_tasks_mins = _c_open_mins + _c_assigned_mins + _c_inprogress_mins + _c_closed_mins
    @completed_tasks = _c_closed_cnt
    @completed_tasks_mins = _c_closed_mins
    @completed_percentage = _c_closed_mins.to_f / @total_tasks_mins if @total_tasks_mins > 0
    @assigned_tasks = _c_assigned_cnt
    @assigned_tasks_mins = _c_assigned_mins
    @in_progress_tasks = _c_inprogress_cnt
    @in_progress_tasks_mins = _c_inprogress_mins
    @unfinished_tasks = _c_open_cnt + _c_assigned_cnt + _c_inprogress_cnt

    @data_list = []
    tasks.group_by(&:transporter_id).each do |transporter_id, transporter_tasks|
      transporter_tasks.group_by(&:task_type_id).each do |task_type_id, type_tasks|
        data = {}
        _total_cnt = type_tasks.count
        _open_cnt = type_tasks.select { |t| t.status == Ct::Task::OPEN }.count
        _assigned_cnt = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.count
        _inprogress_cnt = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.count
        _closed_cnt = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.count
        _total_mins = type_tasks.map(&:sam).sum
        _open_mins = type_tasks.select { |t| t.status == Ct::Task::OPEN }.map(&:sam).sum
        _assigned_mins = type_tasks.select { |t| t.status == Ct::Task::ASSIGNED }.map(&:sam).sum
        _inprogress_mins = type_tasks.select { |t| t.status == Ct::Task::IN_PROGRESS }.map(&:sam).sum
        _closed_mins = type_tasks.select { |t| t.status == Ct::Task::CLOSED }.map(&:sam).sum

        data[:transporter] = Company.find_by_id(transporter_id)
        data[:task_type] = Ct::TaskType.find_by_id(task_type_id)
        data[:assigned_tasks] = _assigned_cnt
        data[:assigned_hours] = _assigned_mins
        data[:in_progress_tasks] = _inprogress_cnt
        data[:in_progress_hours] = _inprogress_mins
        data[:completed_tasks] = _closed_cnt
        data[:completed_hours] = _closed_mins

        data[:_tasks_details] = "Total: #{_total_cnt} (#{_total_mins}), Open: #{_open_cnt} (#{_open_mins}), Assigned: #{_assigned_cnt} (#{_assigned_mins}), In-progress: #{_inprogress_cnt} (#{_inprogress_mins}), Closed: #{_closed_cnt} (#{_closed_mins})"
        @data_list << data
      end
    end
    return @operator_assignment
  end
end
