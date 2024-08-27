# == Schema Information
#
# Table name: revision_request_headers
#
#  id               :integer          not null, primary key
#  entityable_id    :integer
#  creator_id       :integer
#  updater_id       :integer
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  entityable_type  :string(25)
#  revision_type_id :integer
#  active           :boolean          default(TRUE)
#  approver_notes   :string(255)
#  requester_notes  :string(255)
#

class RevisionRequestHeadersController < DesktopController
	# before_filter :management_login_required
	before_filter :set_menu_to_settings
	before_filter :set_second_level_menu_to_hold_types
	before_filter :set_task_type
    before_filter :get_detail, :only => [:view_weight_revision, :update_weight_revision,:view_charge_revision]

	def view_weight_revision
		@consignment_lists = ["weight","volume"]
		@consignment_lists.push("volumetric_weight_input") if !@transport_order.volumetric_weight_input.blank?
		common_method_view_revision
	end

	def view_charge_revision
		common_method_view_revision
	end

	def show_revision_type_subscriptions_list
		@revision_task_lists = RevisionTaskType.fetch_revision_task_types(current_user.employed_by.id)
	end

	def create_revision_task_type_mapping
		@revision_task_lists = RevisionTaskType.fetch_revision_task_types(current_user.employed_by.id)
		@task_types = Ct::TaskType.where(active: true, company_id: current_user.employed_by.id, category:CategoryCode.fetch_revision_task)
		respond_to do |format|
		  format.html
		  format.js { render_to_facebox }
		end
	end

	def create_revision_task_type
		params[:revision_type].delete_if{|k,v| v.blank?}
		params[:revision_type][:current_user_id] = current_user.id
	    if params[:revision_type].key?(:id)
	      @revision_task_type = RevisionTaskType.find(params[:revision_type][:id])
	    else
		  @revision_task_type = RevisionTaskType.new(params[:revision_type])
	    end
		respond_to do |format|
		    status = (params[:revision_type].key?(:id) ? @revision_task_type.update_attributes(params[:revision_type]) : @revision_task_type.save)
		    format.json { render json: (status ? 
		      {id:@revision_task_type.id,revision_type_name:@revision_task_type.revision_type_name,task_type_name:@revision_task_type.task_type.name} : 
		      @revision_task_type.errors)}
		end
	end

	def destroy_revision_type_subscriptions
	    @revision_task_type = RevisionTaskType.find(params[:id])
	    @revision_task_type.destroy

	    respond_to do |format|
	      format.html { redirect_to show_revision_type_subscriptions_list_url }
	      format.json { head :ok }
	    end
	end

  def update_weight_revision
    if @chargeable.present? && @chargeable.contract.blank?
      @chargeable.compute_rate_and_save if @chargeable.automatic_charge_computation_required?
      @chargeable.reload
      @chargeable.create_or_update_transport_order_extension!(is_market_vehicle: true) if @chargeable.contract.blank?
    end

    begin
      revisionable = params[:type] == "Weight" ? @transport_order : @chargeable
      changed_revision_dtl_hash = params[:revision].select {|k, v| params[:revision_check].include?(k) }
      message = RevisionRequestHeader.update_revisons!(current_user, params[:type], params[:type_id], revisionable, changed_revision_dtl_hash)
      flash[:notice] = message
    rescue => ex
      flash[:error] = ex.message.presence || "Revsion update failed"
    end
    redirect_to :back
  end

  private

  def common_method_view_revision
	@revision_header = RevisionRequestHeader.where(active:true,
												   entityable_type:params[:chargeable_type],
												   entityable_id:params[:chargeable_id],
												   revision_type_id:params[:type_id])
	@fields, @field_ids = [], []
	if @revision_header.present?
		@revision_header.each do |rrh| 
			@fields.push(rrh.revision_request_details.map{|rrd| {rrd.field_name => [rrd.requested_value,rrd.notes,rrd.requested_unit,rrd.requested_unit_measure]}})
			@field_ids.push(rrh.revision_request_details.map{|rrd| {rrd.field_id => [rrd.requested_value,rrd.notes,rrd.requested_unit,rrd.requested_unit_measure]}})
		end
	end
	@field_names = @fields.flatten
	@field_ids   = @field_ids.flatten
    respond_to do |format|
      format.html
      format.js  { render_to_facebox }
    end
  end

  def set_task_type
    #if params[:type].present?
      @task_type_flag = TASK
    #end
  end

  def set_second_level_menu_to_hold_types
    @show_second_level_menu = true
    @selected_nav_link = "service_provider"
  end

  def get_detail
	@is_default = TranstechHelper.operational_parameter_for(current_company_id, :can_default_current_charge)
  	if params[:type] == "Weight"
	    @transport_order = find_transport_order(params[:chargeable_id])

	    unless @transport_order
	      flash[:notice] = "Sorry, no such consignment found"
	      redirect_to_referer_or_default consignments_path
	    end
	elsif params[:type] == "Charge"
	    chargeable_type = params[:chargeable_type]
	    unless CHARGEABLE_MODELS.include?(chargeable_type)
	      flash[:error] = "Sorry, it's not a valid url."
	      redirect_back_or_default('/') 
	    else
	      chargeable_id = params[:chargeable_id]
	      # Note: using eval here, so be very careful..
	      model = eval chargeable_type.camelize
	      @chargeable = model.find(chargeable_id)
	      if @chargeable.contract.blank? && @chargeable.find_valid_contracts_for_rate.blank?
	      	flash[:error] = "Sorry, no valid contract found"
	      	respond_to do |format|
	      		format.html { redirect_to :back }
        		format.js { render js: %(window.location.reload()) and return }
        	end
	      else
	      	@charges = @chargeable.return_or_build_charge_line_items
	      end
	    end
	end
  end

  def find_transport_order(id)
    current_user.find_consignment(id) || 
      current_company.challans_or_outgoing_lrs.find_by_id(id) || 
      current_company.incoming_challans.find_by_id(id)
  end


end
