class Uiapi::Ct::TasksController < Uiapi::UiapisController
	# filter_access_to :ct_operator_v2
	before_action 	 :get_operator
	before_action 	 :get_task, except: [:fetch_events]

	def create_event
    get_attributes_for_event
    if @task.upload_update_with_error_handling
      respond_to do |format|
	      format.json {render json: {message: "Task Completed", task_id: @task.id, sub_task_id: @sub_task.try(:id)}, status: 200 }
	    end
    else
      respond_to do |format|
	      format.json {render json: {message: @task.errors.full_messages.uniq.try(:join, ', ') || 'Unable to complete task'}, status: :unprocessable_entity }
	    end
    end
	end

	def connect_call
		begin
      call_integration = ExotelCallIntegration.new(current_company)
      call_integration.connect_call(@operator, params[:driver_no])
      respond_to do |format|
	      format.json {render json: {message: "Calling"}, status: 200 }
	    end
    rescue Exception => e
      respond_to do |format|
	      format.json {render json: {message: e.try(:message) || 'Unable to call'}, status: :unprocessable_entity }
	    end
    end
	end

	def fetch_events
		@task = @operator_assignment.tasks.find_by_id(params[:id])
		@events = @task.try(:eventable).respond_to?(:all_events) ? @task.eventable.all_events(current_user).last(10).reverse.map{|e| {type: e.humanized_event_type, notes: e.description, location: e.location(current_company), occurred_at: Lr.formatted_date2(e.occurred_at, true), reported_by: e.reported_by.presence || e.creator.try(:name)}} : []
    respond_to do |format|
      format.json {render json: {message: "Fetch events Completed", events: @events}, status: 200 }
    end
	end

	private

	def get_attributes_for_event
		return nil if @task.blank? || params[:task].blank?
		params[:task][:service_provider_id] = (@task.trackable.is_a?(Company) && @sub_task.present? ? @sub_task.sub_trackable.try(:service_provider).try(:id) : @task.trackable.try(:service_provider).try(:id))
		params[:task][:trackable_str] = "#{@task.trackable_type}:#{@task.trackable.id}"
		params[:task][:current_user_id] = current_user.id
		params[:task][:event_date] = Time.zone.parse(params[:task][:event_date])
		if @sub_task.present?
			params[:task][:consignment_number] = @sub_task.sub_trackable.try(:number)
			params[:task][:sub_task_id] = @sub_task.id
		end
		case params[:task][:event_type]
		when Ct::Task::EVENT_TYPE_REACHED_DESTINATION
			params[:task][:reached_destination_at] = params[:task][:event_date]
		when Ct::Task::EVENT_TYPE_DELIVERY
			params[:task][:delivered_to] = (@sub_task.presence || @task).eventable.try(:consignee_name)
		end
    @task.assign_attributes(params[:task])
	end

	def get_task
		@task = @operator_assignment.open_tasks([true,false,nil]).find_by_id(params[:id]) if @operator_assignment.present?
		@sub_task = @operator_assignment.open_sub_tasks.find_by_id(params[:sub_task_id]) if @task.present?
		if @task.blank?
			respond_to do |format|
	      format.json {render json: {message: 'Invalid Task'}, status: :unprocessable_entity }
	    end
		end
	end

	def get_operator
		@operator_assignment = Ct::OperatorAssignment.find_by_operator_id(params[:operator_assignment_id])
		@operator = @operator_assignment.try(:operator)
		if @operator.blank?
			respond_to do |format|
	      format.json {render json: {message: 'Operator is Invalid/Blank'}, status: :unprocessable_entity }
	    end
		end
	end
end
