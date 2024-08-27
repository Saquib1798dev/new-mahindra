class Integration::CheckListHeadersController < Integration::IntegrationsController
  #ssl_required  :create
  before_filter :authenticate_api_user
  before_filter :get_object_for_check_list
  before_filter :get_check_list_header

  def find
    _proc = Proc.new do |op, rec|
      op[:builder].tag!('type', rec.cl_type)
      op[:builder].tag!('start_date', TranstechHelper.notify_date(rec.start_date))
      op[:builder].tag!('end-date', TranstechHelper.notify_date(rec.end_date))
      rec.check_list_header_details.where(status: 'Active').to_xml(builder: op[:builder], skip_instruct: true, only: [:id, :question, :response_type, :type_option, :default_type_option], root: 'details')
    end

    if @check_list_header.present?
      xml_data = @check_list_header.to_xml(:only=>[:id, :name], :methods=> [], procs: _proc, :root=>'check_list_header')

      respond_to do |format|
        format.xml  { render xml: xml_data }
        format.json { render json: Hash.from_xml(xml_data).to_json }
      end
    else
      raise ActiveRecord::RecordNotFound, "Invalid Check List Header"
    end
  end

  def update_response
    validate_params_for_response
    if CheckListResponseHeader.create_or_check_list_response(get_response_params)
      respond_to do |format|
        format.xml  { render xml: get_response_params.to_xml }
        format.json { render json: get_response_params.to_json }
      end
    else
      raise ActiveRecord::RecordNotFound, "Unable to update check list"
    end
  end

  private

  def get_check_list_header
    _type = params[:type].try(:strip)
    if ["Customer Onboarding", "Vendor Onboarding", "Vehicle Onboarding", "Branch Onboarding", "Vehicle dispatch"].include?(_type)
      @check_list_header = CheckListHeader.active_checklist_for(_type, nil, nil, current_company)
    elsif _type == "Delivery Feedback"
      @check_list_header = @response.try(:delivery_checklist)
    else
      raise ActiveRecord::RecordNotFound, "Invalid Type"
    end
  end

  def get_response_params
    return @get_response_params if @get_response_params.present?
    @get_response_params = {}
    @get_response_params[:data_entry] = params[:data_entry]
    @get_response_params[:response_type_id] = @response.id
    @get_response_params[:response_type] = @response.class.name
    @get_response_params[:check_list_header_id] = @check_list_header.try(:id)
    @get_response_params
  end

  def get_object_for_check_list
    @response = case params[:response_type]
      when Lr.class_name then Lr.where(tracking_hash: params[:response_type_id]).last
      else raise ActiveRecord::RecordNotFound, "Invalid Response Type"
    end
  end

  def validate_params_for_response
    errors = []
    errors << "Check list header blank" if @check_list_header.blank?
    errors << "Invalid response_id or blank" if @response.blank?
    errors << "Blank data entry" if get_response_params[:data_entry].blank?
    errors << "Invalid Keys in data entry" if @check_list_header.present? && get_response_params[:data_entry].present? && get_response_params[:data_entry].is_a?(Hash) && (get_response_params[:data_entry].keys - @check_list_header.check_list_header_details.pluck('id').map(&:to_s)).present?
    if @response.is_a?(Lr)&& @check_list_header.cl_type == "Delivery Feedback"
      errors << "Already recorded Delivery Feedback for this Lr" if @response.delivery_feedback_recorded?
      errors << "Not yet delivered" if !@response.delivered?
      errors << "After 30 days we can't record Delivery Feedback" if @response.present? && @response.delivered? && (((@response.try(:delivered_at).presence || Time.now) + 30.days) <  DateTime.current)
      errors << "Access Denied" if ![@response.service_provider_id, @response.shipper_id, @response.consignor_company_id, @response.consignee_company_id].include?(current_company_id)
    end
    raise ActiveRecord::RecordNotFound, errors.join(', ') if errors.present?
  end
end
