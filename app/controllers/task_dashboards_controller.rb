class TaskDashboardsController < DesktopController
  before_filter :only => [:assign_tasks] {|c| c.authorize_filter(:assign_task) }
  before_filter :only => [:cancel_or_reject_task_status] {|c| c.authorize_filter([:cancel_task, :execute_task]) }
  before_filter :only => [:create_execute_task, :update_execute_task] {|c| c.authorize_filter(:execute_task) }
  before_filter :only => [:index, :assigned_tasks, :outbox, :assigned_tasks_search, :outbox_search, :show_task_detail, :tasks_summary, :bulk_approval_or_reject_form] {|c| c.authorize_filter(:view_tasks) }
  before_filter :only => [:inbox, :inbox_search, ] {|c| c.authorize_filter(:view_group_task) }
	before_filter :get_task, :only => [:approval_users]
	before_filter :only => [:approval_users] {|c| c.authorize_filter(:view_tasks)}
	before_filter :set_menu_to_tasks
	before_filter :get_trackable, :only => [:create_execute_task, :update_execute_task]
	def index
		@tasks = current_user.has_privilege?("view_group_task") ? current_user.open_tasks(params[:page]) : current_user.assigned_tasks(params[:page])
	end

	def inbox
		@tasks = current_user.open_tasks(params[:page])
	    respond_to do |format|
	      format.html
	      format.js
	    end
	end

	def assigned_tasks
		@tasks = current_user.assigned_tasks(params[:page])
	end

	def outbox
		@tasks = current_user.sent_tasks(params[:page])
	end

	def tasks_summary
		@open_tasks_count, @assigned_tasks_count = current_user.task_count
		@task_type_ids = @open_tasks_count.keys + @assigned_tasks_count.keys
	end

	def bulk_approval_or_reject_form
	    if params["is_open_tasks"] == "true"
	       @tasks = current_user.open_tasks.where(task_type_id: params["task_type_id"]).paginate(page: params["page"])
	    elsif params["is_assigned_tasks"] == "true"
	       @tasks = current_user.assigned_tasks.where(task_type_id: params["task_type_id"]).paginate(page: params["page"])
	    end
	end

	def update_task_status
		@task = Ct::Task.find(params[:id])
		url = get_url_type(params[:type])
	    respond_to do |format|
	      if !@task.closed? && @task.update_attributes(status: Ct::Task::IN_PROGRESS, operator_id:current_user.id)
	        format.html { redirect_to url, notice: "Task was #{params[:state].gsub('_',' ')} sucessfully." }
	        format.js { redirect_to url, notice: "Task was #{params[:state].gsub('_',' ')} sucessfully."  }
        elsif @task.closed?
          format.html { redirect_to url, notice: "Task already closed." }
	        format.js { redirect_to url, notice: "Task already closed." }
	      else
	        format.html { redirect_to url, notice: "Task was not #{params[:state].gsub('_',' ')}." }
	        format.js { redirect_to url, notice: "Task was not #{params[:state].gsub('_',' ')}." }
	      end
	    end
	end

	def edit_note
		@task = Ct::Task.find(params[:id])
		@editable_flag = false
		@edit_datas = []
		@charges = []
		@task_completion_reason_codes = @task&.task_type&.completion_reason_category_code_type.present? ? CategoryCode.list_for(@task&.task_type&.completion_reason_category_code_type, true, current_user.employed_by.id, true) : []
		@task_rejection_reason_codes = @task&.task_type&.rejection_reason_category_code_type.present? ? CategoryCode.list_for(@task&.task_type&.rejection_reason_category_code_type, true, current_user.employed_by.id, true) : []
		if @task.task_type.category_code.name == "Revision"
			@edit_datas = @task.trackable.revision_request_details
			@charges = @task.trackable.entityable.return_or_build_charge_line_items if @task.trackable.revision_type_id == 2 || @task.trackable.revision_type == Event::CHARGE_REVISION
		end
	    respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def re_create_approval_task
		@task = Ct::Task.find(params[:id])
	    respond_to do |format|
	      if @task.recreate_task(current_user)
	        format.html { redirect_to request.referer, notice: "Task created sucessfully." }
	        format.js { redirect_to request.referer, notice: "Task created sucessfully."  }
	      else
	        format.html { redirect_to request.referer, notice: "Unable to create task." }
	        format.js { redirect_to request.referer, notice: "Unable to create task." }
	      end
	    end
	end

	def cancel_or_reject_task_status
		@task = Ct::Task.find(params[:id])
		closing_reason_code_id = (params.has_key?(:ct_task) ? params[:ct_task][:closing_reason_code_id] : nil)
		url = get_url_type(params[:type])
		respond_to do |format|
    	if params[:state].try(:downcase)== "approved" && @task.task_type.completion_reason_category_code_type.present? && closing_reason_code_id.blank?
				format.html { redirect_to url, notice: "Task Completion Reason Code is Required. Task was not #{params[:state]}." }
    		format.json { head :no_content }
    	elsif params[:state].try(:downcase)== "rejected" && @task.task_type.rejection_reason_category_code_type.present? && closing_reason_code_id.blank?
				format.html { redirect_to url, notice: "Task Rejection Reason Code is Required. Task was not #{params[:state]}." }
    		format.json { head :no_content }
			else
				begin
				if params[:type] == "bulk_approve_or_reject" && Ct::Task.bulk_approval_or_reject(params, current_user)
					if params["is_open_tasks"] == 'true' && current_user.open_tasks.where(task_type_id: @task&.task_type_id).count.zero?
					 format.html { redirect_to tasks_summary_task_dashboards_path, notice: "Updated sucessfully."  }
					elsif params["is_assigned_tasks"] == 'true' && current_user.assigned_tasks.where(task_type_id: @task&.task_type_id).count.zero?
           format.html { redirect_to tasks_summary_task_dashboards_path, notice: "Updated sucessfully."  }
					else
					 format.html { redirect_to bulk_approval_or_reject_form_task_dashboards_path(task_type_id: @task.task_type_id, is_open_tasks: params["is_open_tasks"], is_assigned_tasks: params["is_assigned_tasks"]), notice: "Updated sucessfully." }
				  end
	      elsif params[:type] != "bulk_approve_or_reject" && @task.update_task(params, current_user)
	        format.html { redirect_to url, notice: "Updated sucessfully." }
	        format.json { head :no_content }
	      end
				rescue ShipxException => e
					url = params[:type] == "bulk_approve_or_reject" ? bulk_approval_or_reject_form_task_dashboards_path(task_type_id: @task.task_type_id, is_open_tasks: params["is_open_tasks"], is_assigned_tasks: params["is_assigned_tasks"]) : url
					msg = e.message.present? ? e.message : "Task was not #{params[:state]}."
					flash[:error] = msg
		      format.html { redirect_to url }
		      format.json { head :no_content }
        end
    	end
  	end
	end

	def assign_tasks
		@task = Ct::Task.find(params[:id])
		@user_lists = current_user.employed_by.users.select{|user|
			user if user.id != current_user.id && user.task_assignments.where("task_assignments.task_type_id = #{params[:task_type_id]}").present? && user.group_assignments.where("group_assignments.group_id = #{params[:group_id]}").present?
		}
		#if task facility has already been assigned, then we have to select users that belong to that facility
		@user_lists = @user_lists.select{|u| u if u&.facilities&.collect(&:id).include?(@task.location_id)} if @task.location_id.present?
		@users = []
		if @user_lists.present?
			@user_lists.each{ |user| 
				tasks = Ct::Task.where("hold_type_id is not null and (operator_id = ? or creator_id = ?)", user.id,user.id)
			    open_tasks = tasks.select { |t| t.status.eql?(Ct::Task::OPEN) }
			    assigned_tasks = tasks.select { |t| t.status.eql?(Ct::Task::ASSIGNED) }
			    in_progress_tasks = tasks.select { |t| t.status.eql?(Ct::Task::IN_PROGRESS) }
			    _open_cnt, _assigned_cnt, _inprogress_cnt,
        		_open_mins, _assigned_mins, _inprogress_mins = 
        		[open_tasks.count, assigned_tasks.count,
			     in_progress_tasks.count,
			     open_tasks.map(&:sam).sum, assigned_tasks.map(&:sam).sum,
			     in_progress_tasks.map(&:sam).sum]
		        pending = _open_mins + _assigned_mins + _inprogress_mins
		        @users.push({user: user, pending: pending});
			}
		end
	    respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def approval_users
    @users = @task&.approval_users || []
		respond_to do |format|
			format.html
			format.js { render_to_facebox }
		end
	end

	def assign_task_status
		if !params.has_key?(:ct_task)
			status = false
		else
			@task = Ct::Task.find(params[:id])
			status = @task.update_attributes(status: Ct::Task::ASSIGNED, operator_id:params[:ct_task][:operator_id])
		end
		url = get_url_type(params[:type])
		respond_to do |format|
	      if status
	        format.html { redirect_to url, notice: "Task was assigned sucessfully." }
	        format.json { head :no_content }
	      else
	        format.html { redirect_to url, notice: "Task was not assigend" }
	        format.json { head :no_content }
	      end
	    end
	end

	def inbox_search
		@search_result = true
		@display_query = params[:task_dash_search]
		orCondition = false
		condition = []
		@referer = 'task_dashboards#inbox'
		q = "#{params[:task_dash_search]}"
		query = ""
		if q.present? && permitted_to?(:view_group_task,:tasks)
			group_ids = current_user.group_assignments.joins(:group).where("ct_groups.active = ?",true).pluck(:group_id)
	    task_assigns = current_user.task_assignments.joins(:task_type).where("ct_task_types.active = ?",true).pluck(:task_type_id)
	    task_type_ids = current_user.non_tracking_task_type_ids
	    task_type_ids = task_type_ids & task_assigns if task_assigns.present?

      orCondition = true if task_type_ids.present? || group_ids.present?
			condition.push("(reference1:(#{task_type_ids.join(' OR ')}))")  if task_type_ids.present?
			condition.push("(owner:(#{group_ids.uniq.join(' OR ')}))") if group_ids.present?
			condition.push("(facility:(#{[current_user.subscribed_facility_ids + [0]].uniq.join(' OR ')}))") unless current_user.search_across_facilities?
	    condi = condition.join(" AND ")
    	query = condi +" (#{Ct::Task::OPEN_TASK_STATUSES.join(' OR ')})"
			query = query +" (#{q})"
    end
		search = ActsAsXapian::Search.new([Ct::Task], query, :limit => 100, :sort_by_ascending => false)
		@tasks = filter_results(search.results).sort_by(&:id)
		render :action => 'inbox'
	end

	def assigned_tasks_search
		@search_result = true
		@display_query = params[:task_dash_search]
		@referer = 'task_dashboards#assigned_tasks'
		condition = []
		query = ""
		if params[:task_dash_search].present?
			condition.push("(reference1:(#{current_user.non_tracking_task_type_ids.join(' OR ')}))")
			condi = condition.join(" AND ")
			query = condi +" (user:(#{current_user.id})) AND (#{Ct::Task::OPEN_TASK_STATUSES.join(' OR ')}) "
			query = query + "(#{params[:task_dash_search]})"
		end
		search = ActsAsXapian::Search.new([Ct::Task], query, :limit => 100, :sort_by_ascending => false)
		@tasks = filter_results(search.results).sort_by(&:id)
		render :action => 'assigned_tasks'
	end

	def outbox_search
		@search_result = true
		@display_query = params[:task_dash_search]
		@referer = 'task_dashboards#outbox'
		query = ""
		condition = ("(reference1:(#{current_user.non_tracking_task_type_ids.join(' OR ')})) AND (#{current_user.id})")
		query = condition + " (#{params[:task_dash_search]})" if params[:task_dash_search].present?
		search = ActsAsXapian::Search.new([Ct::Task], query, :limit => 100, :sort_by_ascending => false)
		@tasks = filter_results(search.results).sort_by(&:id).reverse!
		render :action => 'outbox'
	end

	def show_task_detail
		@task = Ct::Task.find(params[:id])
	end

	def create_execute_task
		@task  = @trackable.ct_tasks.build
		@task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id, category:CategoryCode.fetch_execute_task)
		group = Ct::Group.find_best_match1(@trackable.service_provider.id, @trackable.shipper.id) if @trackable.is_a?(Lr)
    group = Ct::Group.find_best_match1(@trackable.employed_by.id) if @trackable.is_a?(User)
		@group_id = group.present? ? group&.id : nil
		@operators_list = current_user.employed_by.users.select{|user| 
				user if user.id != current_user.id && user.task_assignments.where("task_assignments.task_type_id = #{@task_types&.first&.id}").present? && user.group_assignments.where("group_assignments.group_id = #{@group_id}").present?
			} if @group_id.present? && @task_types.present?
		@operators_list = @operators_list.presence || []
		get_locations_list_for_trackable if @trackable.is_a?(Lr) || @trackable.is_a?(User)
	
		respond_to do |format|
		  format.html
		  format.js { render_to_facebox }
		end
	end

	def fetch_users_for_execute_task
		_task_type_id = params[:task_type_id]
		_operators_list = current_user.employed_by.users.select{|user|
			user if user.id != current_user.id && user.task_assignments.where("task_assignments.task_type_id = #{_task_type_id}").present? && user.group_assignments.where("group_assignments.group_id = #{params[:group_id]}").present?
		}
		render json: {operators_list: _operators_list}
	end

	def update_execute_task
		if params[:ct_task].present? && params[:ct_task][:task_type_id].present?
			if Ct::Task.create_new_tasks(params,@trackable)
				flash[:notice] = "Task was created sucessfully"
			else
				flash[:error] = "Task was not created"
			end
		else
			flash[:error] = "Please select task type to create task"
		end
		redirect_to :back
	end

	private

	def filter_results(results)
	   	results.collect { |result| result[:model] }.compact
	end

	def get_trackable
		trackable_type = params[:trackable_type]
	    trackable_type = trackable_type.present? ? trackable_type.underscore : nil
	    unless MESSAGEABLE_MODELS.include?(trackable_type)
	      render "#{Rails.root.to_s}/public/404.html"
	      #flash[:error] = "Sorry, it's not a valid url."
	      #redirect_to_referer_or_default('/') and return 
	    else
	      trackable_id = params[:trackable_id]
	      model_name   = trackable_type.camelize
	      if model_name == 'User'
	        @trackable = User.find(trackable_id) #TODO is it secure?
	      elsif (model_name == 'Shipper' || model_name == 'ServiceProvider')
	        @trackable = Company.find(trackable_id)
	      else
	        @trackable = current_user.find_record(model_name, trackable_id)
	      end
	      if @trackable.blank?
	        render "#{Rails.root.to_s}/public/404.html"
	      end
	    end
	end

	def get_locations_list_for_trackable

		if @trackable.is_a?(Lr)	
			facility_list  = @trackable.manifests.map{|m| m&.event_location_facility_list(current_user,nil,false)&.map{|v| Facility.find_by_id(v[1])}}.flatten.uniq.compact
			@locations_list = facility_list.map{|f| f.service_provider_facility.present? ? f.service_provider_facility : (f&.inventory_facility&.company_id == @trackable.service_provider_id ? f : nil)}
			_service_provider_facilities = @trackable.manifests.collect(&:service_provider_facilities).flatten.uniq
			@locations_list << _service_provider_facilities
			if @trackable.current_location_facility.present?
				if @trackable.current_location_facility.service_provider_facility.present? 
					@lr_location_facility =  @trackable.current_location_facility.service_provider_facility
				elsif @trackable.current_location_facility&.inventory_facility&.company_id == @trackable.service_provider_id
					@lr_location_facility = @trackable.current_location_facility.inventory_facility
				else
					@lr_location_facility = nil		
				end
			elsif @trackable.previous_location_facility_id.present?
				previous_location_facility = Facility.find_by_id(@trackable.previous_location_facility_id)
				if previous_location_facility.service_provider_facility.present?
					@lr_location_facility = previous_location_facility&.service_provider_facility
				elsif previous_location_facility&.inventory_facility&.company_id == @trackable&.service_provider_id
					@lr_location_facility = previous_location_facility&.inventory_facility
				else
					@lr_location_facility = nil
				end
			else
				@lr_location_facility = nil
			end
			@locations_list << @lr_location_facility if @lr_location_facility.present?
			@locations_list << @trackable.pickup_branch 
			@locations_list << @trackable.delivery_branch
			@locations_list << @trackable.pickup_branch.parent_facility if @trackable.pickup_branch.present?
			@locations_list << @trackable.delivery_branch.parent_facility if @trackable.delivery_branch.present?
			@locations_list += [@trackable.contract.invoice_from, @trackable.contract.invoice_to] if @trackable.contract.present?
			@locations_list = @locations_list.flatten.compact.uniq
		elsif @trackable.is_a?(User)
			@locations_list = current_user&.employed_by&.facilities
		end

	end

	def get_url_type(type)
		url = (type == "Sent" ? :outbox_task_dashboards : type == "assigned" ? :assigned_tasks_task_dashboards : :inbox_task_dashboards)
	end

	def get_task
		@task = current_user&.find_non_tracking_task_by_id(params[:id])
	end

end
