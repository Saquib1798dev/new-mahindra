class Uiapi::Ct::OperatorsController < Uiapi::UiapisController
	# filter_access_to :ct_operator_v2
	before_action 	 :get_operator
	DELIVERED       			= Lr::DELIVERED
	DELIVERED_WITH_DELAY	= 'delivered_with_delay'
	IN_TRANSIT            = Event::IN_TRANSIT
	IN_TRANSIT_WITH_DELAY = 'in_transit_with_delay'

	def filter_data
		if params[:task_status].present? && params[:task_id].blank?
			tasks = (Ct::Task::CLOSED == params[:task_status] ? @operator_assignment.all_completed_tasks : @operator_assignment.all_open_tasks)
			tasks = tasks.select{|t| (t.is_a?(Ct::SubTask) ? t.task.try(:transporter_id) : t.transporter_id ) == params[:ba].to_i} if params[:ba].present?
			tasks = tasks.select{|t| (t.is_a?(Ct::SubTask) ? t.task.try(:location_id) : t.location_id ) == params[:location].to_i} if params[:location].present?

			if [DELIVERED, DELIVERED_WITH_DELAY, IN_TRANSIT_WITH_DELAY, IN_TRANSIT].include?(params[:delivery_status])
				tasks = tasks.select do |task|
					trackable = (task.respond_to?(:sub_trackable) ? task.sub_trackable : (task.trackable.is_a?(Manifest) ? task.trackable.challan : task.trackable))
					return false unless trackable.is_a?(TransportOrder)
					case params[:delivery_status]
      			when DELIVERED then trackable.delivered?
      			when DELIVERED_WITH_DELAY then trackable.delivered? && trackable.original_eta < trackable.delivered_at
      			when IN_TRANSIT_WITH_DELAY then trackable.original_eta.present? && trackable.current_eta.present? && trackable.original_eta < trackable.current_eta
      			when IN_TRANSIT then !trackable.delivered? && trackable.original_eta.present? && trackable.current_eta.present? && trackable.original_eta >= trackable.current_eta
      		end
				end
			end
			tasks = tasks.paginate(:page => params[:page], :per_page => 10)
			respond_to do |format|
	      format.json {render json: {tasks:  @operator_assignment.get_tasks_hash(tasks)}, status: 200 }
	    end
		else
			open_tasks           = @operator_assignment.all_open_tasks
			closed_tasks         = @operator_assignment.all_completed_tasks
			tasks              	 = (tasks.to_a + open_tasks.to_a).select{|t| t.is_a?(Ct::Task)}
			task_status  		     = [Ct::Task::OPEN, Ct::Task::CLOSED].map{|s| {label: s.try(:titleize), value: s}}
			delivery_status	   	 = [IN_TRANSIT, IN_TRANSIT_WITH_DELAY, DELIVERED, DELIVERED_WITH_DELAY].map{|s| {label: s.try(:titleize), value: s}}.unshift({label: "Select Status", value: ''})
			open_delivery_status = [IN_TRANSIT, IN_TRANSIT_WITH_DELAY].map{|s| {label: s.try(:titleize), value: s}}.unshift({label: "Select Status", value: ''})
			transporters 		   	 = current_company.vendors.where(id: tasks.map(&:transporter_id)).map{|c| {label: c.name,value: c.id}}.unshift({label: "Select BA", value: ''})
			locations    		   	 = tasks.map{|t| {label: t.location_name, value: t.location_id}}.uniq.unshift({label: "Select Location", value: ''})
			trip_event_types   	 = Ct::Task::TRIP_EVENT_TYPES.map{|s| {label: s.try(:titleize), value: s}}.unshift({label: "Select Event", value: ''})
			lr_event_types 	 	   = [Ct::Task::EVENT_TYPE_REACHED_DESTINATION, Ct::Task::EVENT_TYPE_DELIVERY].map{|s| {label: s.try(:titleize), value: s}}.unshift({label: "Select Event", value: ''})
			trip_delay_reasons 	 = Lr.allowed_delay_reason_list(current_company_id).map{|_rec| {label: _rec.first, value: _rec.last.to_s}}
			lr_delay_reasons   	 = Lr.allowed_delay_reason_list(current_company_id).map{|_rec| {label: _rec.first, value: _rec.last.to_s}}
			respond_to do |format|
	      format.json {render json: {open_task_count: open_tasks.size, completed_task_count: closed_tasks.size, task_status: task_status, delivery_status: delivery_status, open_delivery_status: open_delivery_status, locations: locations, ba: transporters, tasks: @operator_assignment.get_tasks_hash(open_tasks.paginate(:page => 1, :per_page => 10)), trip_event_types: trip_event_types, trip_delay_reasons: trip_delay_reasons, lr_event_types: lr_event_types, lr_delay_reasons: lr_delay_reasons}, status: 200 }
	    end
	  end
	end

	private

	def get_operator
		@operator_assignment = Ct::OperatorAssignment.find_by_operator_id(params[:id])
		@operator = @operator_assignment.try(:operator)
		if @operator.blank?
			respond_to do |format|
	      format.json {render json: {message: 'Operator is Invalid/Blank'}, status: :unprocessable_entity }
	    end
		end
	end
end