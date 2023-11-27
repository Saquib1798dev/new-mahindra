# == Schema Information
#
# Table name: ct_tasks
#
#  id                    :integer          not null, primary key
#  reference             :string(255)
#  task_type_id          :integer
#  customer_id           :integer
#  task_priority         :string(255)
#  start_no_earlier_than :datetime
#  transporter_id        :integer
#  trackable_id          :integer
#  trackable_type        :string(25)
#  valid_shifts          :string(255)
#  eta                   :datetime
#  group_id              :integer
#  operator_id           :integer
#  status                :string(15)
#  notes                 :text
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  tracking_rule_id      :integer
#  closed_at             :datetime
#  creator_id            :integer
#  updater_id            :integer
#  hold_type_id          :integer
#
# Indexes
#
#  idx_ct_tasks_task_type_id_status_start_time  (task_type_id,status,start_no_earlier_than)
#  idx_tasks1                                   (group_id,status,closed_at,start_no_earlier_than,operator_id)
#

class Ct::TasksController < Ct::BaseController
  def index
    orCondition = false
    condition = []
    q = "#{params[:q]}"
    if q.present?
      query = ""
      orCondition = true if params['group_id'].present? || params['task_type_id'].present? ||
                            params['shift_id'].present? || params['operator_id'].present?
      condition.push("(owner:#{params['group_id']})")  if params['group_id'].present?
      condition.push("(reference1:#{params['task_type_id']})") if params['task_type_id'].present?
      condition.push("(shift:#{params['shift_id']})") if params['shift_id'].present?
      condition.push("(user:#{params['operator_id']})") if params['operator_id'].present?
      if orCondition
        condi = "((" + condition.join(" AND ") + ") AND (#{Ct::Task::STATUSES.join(' OR ')}))"
      else
        condition.push("((user:(#{current_user.id})) AND (#{Ct::Task::STATUSES.join(' OR ')}))")
        condi = condition.join(" AND ")
      end
      query = condi
      query = query +" (#{q})" if q.present?
      search = ActsAsXapian::Search.new([Ct::Task], query, :limit => 100, :sort_by_ascending => false)
      @tasks = filter_results(search.results)
    else
      @task_type = Ct::TaskType.where(company_id: current_company.id).find(params[:task_type_id]) if params[:task_type_id].present?
      @shift = Ct::Shift.where(company_id: current_company.id).find(params[:shift_id]) if params[:shift_id].present?
      @group = Ct::Group.where(company_id: current_company.id).find(params[:group_id]) if params[:group_id].present?
      @operator = current_company.users.find(params[:operator_id]) if params[:operator_id].present?
      if [@task_type, @shift, @group, @operator].compact.blank?
        flash[:notice] = "Insufficient parameters"
        redirect_to ct_dashboard_path
      else
        if params["version"] == "new"
          @tasks = Ct::Task.fetch_tasks_new(params.merge({number: params[:q]}))
        else
          @tasks = Ct::Task.fetch_tasks(params.merge({number: params[:q]}))
        end
      end

      respond_to do |format|
        format.html
        format.xls {
          @tasks.each { |t| t.update_attribute(:status, Ct::Task::IN_PROGRESS) }
          cols = [[:event_type, "Event Type"],
                  [:task_type, "Task Type"],
                  [:task_id, "Task ID"],
                  [:sub_task_id, "Sub Task ID"],
                  [:service_provider_id, "Service Provider ID"],
                  [:service_provider_name, "Service Provider Name"],
                  [:actual_service_provider_id, "Actual Service Provider ID"],
                  [:actual_service_provider_name, "Actual Service Provider Name"],
                  [:trip_id, "Trip ID"],
                  [:trip_number, "Trip#"],
                  [:lr_id, "LR ID"],
                  [:consignment_number, "Consignment#"],
                  [:shipper_name, "Shipper Name"],
                  [:origin_city, "Origin City"],
                  [:consignee_company_name, "Consignee Company Name"],
                  [:destination_city, "Destination City"],
                  [:driver_name, "Driver Name"],
                  [:driver_mobile, "Driver Mobile"],
                  [:vehicle_registration, "Vehicle Registration #"],
                  [:last_event_type, "Last Event Type"],
                  [:last_event_notes, "Last Event Notes"],
                  [:last_intransit_location, "Last In-Transit Location"],
                  [:last_intransit_date_time, "Last In-Transit Date / Time"],
                  [:original_eta, "Original ETA"],
                  [:current_eta, "Current ETA"],
                  [:revised_eta, "Revised ETA"],
                  [:event_date, "Event Date"],
                  [:event_location, "Event Location"],
                  [:delivered_with_exception, "Delivered with exception"],
                  [:delivered_to, "Delivered to"],
                  [:reached_destination_at, "Vehicle Reached Time"],
                  [:noted, "Notes"],
                  [:delivery_delay_reason, "Delivery delay reason"]]
          highlighted = ["Event Type", "Revised ETA", "Event Date", "Event Location", "Delivered with exception", "Delivered to","Vehicle Reached Time", "Notes", "Delivery delay reason"]
          send_data(TranstechHelper.to_xls(@tasks.map(&:to_rows).flatten,
                      columns: cols.map(&:first),
                      headers: cols.map(&:last),
                      highlighted: highlighted,
                      header_format: {weight: :bold, color: :black}),
                    filename: "tasks-#{current_user.name.parameterize}-#{Time.current.strftime('%Y-%m-%d-%H-%M-%S')}.xls")
          return
        }
      end
    end
  end

  def assign_to_operator
    @shift = Ct::Shift.find(params[:shift_id])
    @group = Ct::Group.find(params[:group_id])
    @start_time, @end_time = @shift.earliest_start_and_end(Time.current)

    @count = params[:tasks].inject(0) do |tasks_count, task_set|
      customer_id, transporter_id, task_type_id, priority = task_set.split('_')
      customer = Company.find_by_id(customer_id)
      transporter = Company.find_by_id(transporter_id)
      task_type = Ct::TaskType.find_by_id(task_type_id)
      tasks_count + Ct::Task.fetch_tasks(group_id: @group.id,
                                         shift_id: @shift.id,
                                         status: Ct::Task::OPEN,
                                         start_time: @start_time,
                                         end_time: @end_time,
                                         customer_id: customer.try(:id),
                                         transporter_id: transporter.try(:id),
                                         task_type_id: task_type.try(:id),
                                         task_priority: priority).count
    end
    op_ids = Ct::OperatorAssignment.where(group_id: @group.id).joins(:shift).where("ct_shifts.id = ?", @shift.try(:id)).map(&:id)

    @operators_list = Ct::OperatorAssignment.where(id: op_ids).map(&:operator).map { |operator|
      if operator.present?
        _open_cnt, _assigned_cnt, _inprogress_cnt, _closed_cnt,
        _open_mins, _assigned_mins, _inprogress_mins, _closed_mins =
          Ct::Task.fetch_task_stats(group_id: @group.id,
                                    shift_id: @shift.id,
                                    operator_id: operator.id,
                                    start_time: @start_time,
                                    end_time: @end_time)

        load = (_open_mins + _assigned_mins + _inprogress_mins + _closed_mins).to_f * 60 / (@end_time - @start_time)
        pending = _open_mins + _assigned_mins + _inprogress_mins
        {operator: operator, load: load, pending: pending}
      end
    }.compact

    respond_to do |format|
      format.js { render_to_facebox }
    end
  end

  def save_assignments
    @shift = Ct::Shift.find(params[:shift_id])
    @group = Ct::Group.find(params[:group_id])
    @start_time, @end_time = @shift.earliest_start_and_end(Time.current)
    @operator = User.find_by_id(params[:operator_id])

    @assigned_count = 0
    if params[:tasks].present? && @operator.present?
      params[:tasks].each do |task_set|
        customer_id, transporter_id, task_type_id, priority = task_set.split('_')
        customer = Company.find_by_id(customer_id)
        transporter = Company.find_by_id(transporter_id)
        task_type = Ct::TaskType.find_by_id(task_type_id)
        selected_tasks = Ct::Task.fetch_tasks(group_id: @group.id,
                                              shift_id: @shift.id,
                                              status: Ct::Task::OPEN,
                                              start_time: @start_time,
                                              end_time: @end_time,
                                              customer_id: customer.try(:id),
                                              transporter_id: transporter.try(:id),
                                              task_type_id: task_type.try(:id),
                                              task_priority: priority)

        if params[:tasks].count.eql?(1) && params[:count].to_i > 0
          selected_tasks = selected_tasks.first(params[:count].to_i)
        end
        selected_tasks.each { |t|
          t.update_attributes({operator_id: @operator.id, status: Ct::Task::ASSIGNED})
          @assigned_count += 1
        }
      end
    end

    flash[:notice] = "Assigned #{@assigned_count} tasks to #{@operator.name}" if @operator.present?
    redirect_to ct_supervisor_assignment_dashboard_path(shift_group: "#{@shift.id}_#{@group.id}")
  end

  def request_close
    @task = Ct::Task.find(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def close
    @task = Ct::Task.find(params[:id])
    if !@task.task_type.company_id.eql?(current_company.id)
      redirect_to ct_dashboard_path
    else
        @task.close!(params[:reason])
        flash[:success] = "Task closed"
        redirect_to request.referrer || ct_dashboard_path
      #end
    end
  end

  def relinquish
    @task = Ct::Task.find(params[:id])
    if !@task.task_type.company_id.eql?(current_company.id)
      redirect_to ct_dashboard_path
    else
      @task.unassign!
      flash[:success] = "Task unassigned"
      redirect_to request.referrer || ct_dashboard_path
    end
  end

  def show
    @task = Ct::Task.find(params[:id])
    if !@task.task_type.company_id.eql?(current_company.id)
      redirect_to ct_dashboard_path
    end
  end

  def map_view
    @task = Ct::Task.find_by_id_and_operator_id(params[:id], current_user.try(:id))
    @eventable = @task.eventable.is_a?(Company) ? @task.sub_tasks.find_by_id(params[:sub_task_id]).try(:sub_trackable) : @task.eventable
    if @eventable.present?
      lat, lng, location, last_time = @eventable.last_tracked_latlng_location
      @last_time = last_time
      @current_location = {title: location, position: [lat.to_f, lng.to_f], icon: "http://maps.google.com/mapfiles/ms/icons/truck.png"}
      if @eventable.is_a?(Manifest)
        trip_dest = @eventable.try(:final_destination_facility)
        trip_dest_hash = [{title: trip_dest.try(:full_name), position: trip_dest.try(:coordinate).try(:latlng), icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}]
        @stops = @eventable.added_lrs.map(&:destination_coordinate).map{ |c| {title: c.try(:facility).try(:full_name).presence || c.try(:area_and_city), 
                                                                    position: c.try(:latlng),
                                                                    icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}}
        @stops = ([@current_location] + @stops + trip_dest_hash).uniq{|l| l[:title]}
      elsif @eventable.is_a?(Lr) && @eventable.consignee_address.present? && @eventable.consignee_address.try(:lat).present?
        @stops = [@current_location] + [{title: @eventable.consignee_address.try(:full_name),
                  position: [@eventable.consignee_address.try(:lat).try(:to_f), @eventable.consignee_address.try(:lng).try(:to_f)], icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}]
        @stops =  @stops.uniq{|l| l[:position]}
      elsif @eventable.is_a?(Lr)
        city_state = PinCode.get_city_state_for(@eventable.consignee_pin).try(:join, ",").presence || "#{@eventable.consignee_city}, #{@eventable.consignee_state}"
        coordinate = City.city_for(city_state).try(:coordinate)
        @stops = [@current_location] + [{title: city_state,
                  position: [coordinate.try(:lat).try(:to_f), coordinate.try(:lng).try(:to_f)], icon: "http://maps.google.com/mapfiles/ms/icons/red-dot.png"}]
        @stops =  @stops.uniq{|l| l[:position]}
      end
    end
  end

  def record_event
    @task = Ct::Task.find_by_id(params[:id]) 
    @sub_task = Ct::SubTask.find_by_id(params[:sub_task_id]) if params[:sub_task_id].present?
    unless @task.status.in?(Ct::Task::CLOSED)
      respond_to do |format|
        format.html
        format.js { render_to_facebox }
      end
    else
      flash[:error] = "Task is already Completed"
      redirect_to ct_dashboard_path
    end
  end

  def event_update
    @task = Ct::Task.find_by_id(params[:id])
    @sub_task = Ct::SubTask.find_by_id(params[:sub_task_id]) if params[:sub_task_id].present?
    unless @task.status.in?(Ct::Task::CLOSED)
      @task.assign_attributes(params[:task])
      if @task.upload_update_with_error_handling
        flash[:success] = "Task Completed"
        redirect_to ct_dashboard_path
      else
        render :action => 'record_event', id: @task.id , sub_task_id: @sub_task.try(:id)
      end
    else
      flash[:error] = "Task already Completed"
      redirect_to ct_dashboard_path
    end
  end

  private

  def filter_results(results)
    results.collect { |result| result[:model] }
  end

end
