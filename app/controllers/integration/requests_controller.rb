class Integration::RequestsController < Integration::IntegrationsController 
  before_filter :authenticate_api_user
  #ssl_required :create, :detail, :cancel, :initiated, :received
  before_filter :only => [:create, :cancel, :attach  ] {|c| c.api_authorize_filter(:execute_request_manage_apis) }
  before_filter :only => [:detail, :initiated, :received  ] {|c| c.api_authorize_filter([:execute_request_view_apis, :execute_request_manage_apis]) }

  def create
    rqst = Quote.new(sanitize_multi_child_nodes(params[:request]))
    rqst.current_user = @current_user
    #rqst.requester = @current_user.employed_by
    rqst.save!
    render_response(rqst.to_xml(:only => ([:id, :status] + REQUEST_ID_ATTRIBUTES), :methods => [:readable_status], :root=>'request'))
  end

  def detail
    rqst = @current_user.find_request(params[:id])
    raise ActiveRecord::RecordNotFound, "Couldn't find request with ID=#{params[:id]}" unless rqst
    parent_attributes, children = get_template
    render_response(rqst.to_xml(:only=>{}, :methods=> parent_attributes, :include=> children, :root=>'request'))
  end

  def cancel
    rqst = @current_user.find_request(params[:id])
    raise ActiveRecord::RecordNotFound, "Couldn't find request with ID=#{params[:id]}" unless rqst
    raise APIError.new(message: "Request #{rqst.reference_number} can't be canceled now, please check the status", status: APIError::RecordInvalid, code: "API00015") unless rqst.can_cancel?

    request_params = {}
    if params[:request].present?
      request_params[:reason_for_closing_additional_text] = params[:request][:reason_for_closing_additional_text]
      reason_for_closing = params[:request][:reason_for_closing]
      request_params[:reason_for_closing] = CategoryCode.where(category: REASON_FOR_CANCEL_REQUEST, name: reason_for_closing, company_id: current_company_id).last&.id
      request_params[:reason_for_closing_text] = reason_for_closing
    end

    raise APIError.new(message: "Couldn't cancel request #{rqst.reference_number}", status: APIError::RecordInvalid, code: "API00015") unless request_params[:reason_for_closing].present? && rqst.cancel(request_params)
    render_response(rqst.to_xml(:only=>[:id, :status], :methods => [:readable_status, :reason_for_closing, :reason_for_closing_additional_text], :root=>'request'))
  end

  def initiated
   query = Quote.where(:requester_id => @current_user.employed_by_id)

    #for supporting last id
    query = query.where('requests.id > ?', params[:last_id].to_i) if params[:last_id] 

    query = add_criteria_filter(Request, params[:request], query) if params[:request]
    query = add_permission_filter(Request, @current_user.employed_by_id, MANAGE, query)

    #paging support
    page = (params[:page].blank? || params[:page].to_i <= 0) ? 1 : params[:page].to_i

    rqsts = query.order('requests.id ASC').preload(:lrs).paginate(:page => page, :per_page => INTEGRATION_MAX_RECORDS)

    if rqsts.present?
      parent_attributes, children = get_template
      render_response(rqsts.to_xml(:only => {}, :methods=>parent_attributes, :include=>children, :root => 'requests'))
    else
      render_response({}.to_xml(:root => 'requests'))
    end
  end

  def received
    query = QuoteServiceProviderResponse.where(:is_response_for_self_request => false)
    query = query.where("service_provider_id = ? OR mediator_id = ?", @current_user.employed_by_id, @current_user.employed_by_id)

    #for supporting last id
    query = query.where('request_id > ?', params[:last_id].to_i) if params[:last_id].to_i > 0 


    # applying input criteria to associated requests
    inner_query = Request.select('1').where("id = #{QuoteServiceProviderResponse.table_name}.request_id")
    inner_query = add_criteria_filter(Request, params[:request], inner_query) if  params[:request]

    query = query.where(inner_query.exists)

    # checking for permissions
    query = add_permission_filter(QuoteServiceProviderResponse, @current_user.employed_by_id, READ_WRITE, query)

    #paging support
    page = (params[:page].blank? || params[:page].to_i <= 0) ? 1 : params[:page].to_i

    responses = query.order('request_id ASC').includes([{:request=>[:lrs]}]).paginate(:per_page=>INTEGRATION_MAX_RECORDS, :page=>page)

    rqsts = responses.collect{|res| res.request}

    if rqsts.present?
      parent_attributes, children = get_template
      render_response(rqsts.to_xml(:only => {}, :methods=>parent_attributes, :include=>children, :root => 'requests'))
    else
      render_response({}.to_xml(:root => 'requests'))
    end
  end

  def attach
    get_request_for_attachment
    raise APIError.new(message: "Invalid attachment type", status: APIError::RecordInvalid, code: "API00014") unless Attachment.document_type_list(@request, @current_company.try(:id)).map(&:first).map(&:downcase).include?(params[:attachment_type].downcase) 
    raise APIError.new(message: "Invalid file", status: APIError::RecordInvalid, code: "API00015") unless params[:file].present?
    @request.attachments.build(document: params[:file], document_type: params[:attachment_type])
    raise APIError.new(message: "Unable to save attachment", status: APIError::RecordInvalid, code: "API00015") unless @request.save
    render_response(@request.to_xml(only: [:id], methods: [:number], root: :request))
  end

  private

  REQUEST_ID_ATTRIBUTES = [:origin_facility_id, :destination_facility_id, :consignor_company_id, :consignee_company_id, :consignor_user_id, :consignee_user_id]
  LR_METHODS = [:id, :number, :state, :invoice_number, :consignment_value, :weight, :weight_measure, :number_of_items, :current_eta, :loading_finished_at, :dispatch_date, :delivered_at, :tracking_hash_url, :current_location]
  EVENT_ATTRIBUTES = [:event_type, :description, :occurred_at]

  def get_template
    parent_attributes = [:reference_number, :id, :status, :type]
    parent_attributes += [:consignor_company_name, :pickup_area, :origin_input]
    parent_attributes += [:pickup_requested_at, :ready_for_pickup_at]
    parent_attributes += [:consignee_company_name, :delivery_area, :destination_input]
    parent_attributes += [:is_booked]
    parent_attributes += [:weight, :weight_measure]
    parent_attributes += [:is_full_load, :truck_category_id, :number_of_trucks_required]
    parent_attributes += [:additional_email, :additional_contact_name, :additional_mobile, :additional_notes]
    parent_attributes += [:readable_status, :external_reference_number]
    parent_attributes += REQUEST_ID_ATTRIBUTES

    children = {:lrs=> {:only => {}, :methods => LR_METHODS, :include =>{:events => {:only => {}, :methods => EVENT_ATTRIBUTES}, :attachments => {:only => {}, :methods => [:document_file_name, :document_type]}}}, :events => {:only => {}, :methods => EVENT_ATTRIBUTES}}

    return [parent_attributes, children]
  end

  def get_request_for_attachment
    if current_company.is_a?(ServiceProvider)
      @request = Quote.where(id: params[:id]).detect{|r| r.booked_response.service_provider_id == @current_company.id}
    else
      @request = Quote.where(id: params[:id], requester_id: @current_company.id).last
    end
    raise APIError.new(message: "Invalid request", status: APIError::RecordInvalid, code: "API00006") if @request.blank?
  end
end
