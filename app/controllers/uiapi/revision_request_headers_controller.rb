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

class Uiapi::RevisionRequestHeadersController < Uiapi::UiapisController
	#before_action :management_login_required
	before_action :set_task_type
  before_action :get_detail, :only => [:update_weight_revision,:view_charge_revision]

	
	def view_charge_revision
		common_method_view_revision
	end



	def update_weight_revision
		begin
			revisionable = params[:type] == "Weight" ? @transport_order : @chargeable
			changed_revision_dtl_hash = params[:revision].select {|k, v| params[:revision_check].include?(k) }
			message = RevisionRequestHeader.update_revisons!(current_user, params[:type], params[:type_id], revisionable, changed_revision_dtl_hash)
			if @chargeable.supplementary_service_order_bill? 
				supplementary_service_order = @chargeable.supplementary_service_order
				supplementary_service_order&.create_general_event({description: "#{@chargeable.events.last.description}", creator_id: @chargeable.events.last.creator_id}) if supplementary_service_order.present?
			end
			respond_to do |format|
				format.json {render json: { response: { message: message } }, status: :ok }
			end
		rescue => ex
			respond_to do |format|
				format.json {render json: {exception: {message: ex.message.presence || "Revision was not created"}}, status: :unprocessable_entity}
			end
		end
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
	charges_json = @charges.as_json(methods: [:is_penalty, :display_description])
	respond_to do |format|
      format.json {render json: { :charges=> charges_json, :field_ids=> @field_ids, :is_default=>@is_default} }
    end
  end

  def set_task_type
    #if params[:type].present?
      @task_type_flag = TASK
    #end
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
	      unless @chargeable.present? && current_user.has_access?(@chargeable)
	        respond_to do |format|
	          format.json { render json: { exception: { message: "Unable to Process" } }, status: :unprocessable_entity }
	        end
      	end  
	      @charges = @chargeable.return_or_build_charge_line_items
	    end
	end
  end

  def find_transport_order(id)
    current_user.find_consignment(id) || 
      current_company.challans_or_outgoing_lrs.find_by_id(id) || 
      current_company.incoming_challans.find_by_id(id)
  end


end
