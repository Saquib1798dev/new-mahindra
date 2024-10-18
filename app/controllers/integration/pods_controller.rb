class Integration::PodsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :only => [:list, :in_service_provider, :get_lrs ] {|c| c.api_authorize_filter(:execute_pod_view_apis) }

  def list
    company = in_service_provider(params[:lr]).presence || current_user.company
    params['lr']['pod-document-type'] = params['lr']['pod-document-type'].present? ? params['lr']['pod-document-type'] : 'EPOD'
    lrs = get_lrs(params, company)
    if lrs.present?
      parent_attributes, children = get_template
      respond_to do |format|
        format.xml  { render xml: lrs.to_xml(only: {}, methods: parent_attributes, include: children, procs: get_proc, root: 'lrs')}
        format.json { render json: get_json_for_list(lrs, parent_attributes, children) }
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: 'lrs') }
        format.json { render json: {lrs: []}.as_json }
      end
    end
  end

  def in_service_provider(lr_params)
    return nil unless lr_params.present?
    service_provider_id = lr_params[:service_provider_id].presence || lr_params['service-provider-id'].presence
    service_provider_code = lr_params[:service_provider_code].presence || lr_params['service-provider-code'].presence
    return nil if service_provider_id.blank? && service_provider_code.blank?
    service_providers = current_user.company.vendor_companies_for(service_provider_id, service_provider_code, nil)
    raise APIError.new(message: "Unable to determine service provider", status: APIError::RecordInvalid, code: "API00052") if service_providers&.size != 1
    service_providers.first
  end

  def get_lrs(params, company)
    identifier = params[:lr].present? && params[:lr][:number].presence || nil
    validate_import(params, identifier)
    if identifier.present?
      identifier = [identifier].flatten.compact.map(&:to_s)
      lrs = Lr.where(number:identifier).where(state: Lr::DELIVERED)
      lrs = add_pod_recorded_time(lrs, params).compact.map(&:master_lr).compact
      lrs = lrs.select{ |lr| lr.shipper_id == params[:lr][:shipper_id].to_i} if params[:lr][:shipper_id].present?
      lrs = lrs.select{ |lr| lr.present?  && lr.service_provider_id == company.id && [lr.shipper_id, lr.service_provider_id, lr.consignor_company_id, lr.consignee_company_id].compact.include?(current_company_id)}.compact
      lrs.compact
    else
      params = get_params_for_query(params,company)
      query = company.lrs.where(state: Lr::DELIVERED)
#      query = query.where("shipper_id = ? OR consignor_company_id = ? OR consignee_company_id = ?", current_company_id, current_company_id, current_company_id) if company.id != current_company_id
      query = query.where(shipper_id: current_company_id) if company.id != current_company_id
      query = query.where('id > ?', params[:last_id].to_i) if params[:last_id].present?
      query = add_criteria_filter(Lr, params[:lr].reject{|k,v| ["invoice_number", "invoice-number"].include?(k)}, query) if params[:lr].present?
      query = get_inner_criteria_for(query, params[:lr]) if params[:lr].present?
      query = add_pod_recorded_time(query, params)
      query = query.order('id ASC')
      lr_includes = [:provided_service, :events, :attachments, :consignor_address, :consignee_address]
      lr_includes += [{ secondary_transport_orders: [:provided_service, :events, :attachments] }]

      if params[:page].present? && params[:page].to_i > 0
        query = query.includes(lr_includes)
        lrs = query.paginate(page: params[:page].to_i, per_page: INTEGRATION_MAX_RECORDS).all
      else
        lr_ids = query.select(:id).map(&:id).first(100)
        lrs = Lr.where(id: lr_ids).order('id ASC').includes(lr_includes).all
      end
      lrs
    end
  end

  private 

  def add_pod_recorded_time(query, params)
    from_pod_recorded_at, to_pod_recorded_at = get_pod_event_at_range(params[:lr])
    pod_recorded_at = convert_value(params[:lr][:pod_recorded_at].presence || "", :datetime)

    exists_str = "exists (select '1' from events where event_type in (?) AND eventable_type = ? AND eventable_id = transport_orders.id"
    exists_arr = [[Event::POD_COPY_RECEIVED, Event::EPOD_COPY_RECEIVED], 'TransportOrder']
    if from_pod_recorded_at.present? &&  to_pod_recorded_at.present?
      exists_str += " AND occurred_at BETWEEN ? AND ?"
      exists_arr << from_pod_recorded_at << to_pod_recorded_at
    elsif pod_recorded_at.present?
      exists_str = " AND occurred_at = ?"
      exists_arr << pod_recorded_at
    end
    exists_str += ")"
    query.where(exists_str, *exists_arr)
  end

  def get_inner_criteria_for(query, params)
    do_number = params[:delivery_order_number].presence || params['delivery-order-number'].presence || nil
    invoice_number = params[:invoice_number].presence || params['invoice-number'] || nil
    if do_number.present? || invoice_number.present?
      ci_lr_ids = ConsignmentInvoice.select('lr_id')
      ci_lr_ids = ci_lr_ids.where(delivery_order_number: do_number) if do_number.present?
      ci_lr_ids = ci_lr_ids.where(invoice_number: invoice_number) if invoice_number.present?
      ci_lr_ids = ci_lr_ids.map(&:lr_id)
      if ci_lr_ids.present?
        query = query.where(id: ci_lr_ids)
      elsif invoice_number.present?
	      query = query.where(invoice_number: invoice_number)
      end
    end
    query
  end

  def validate_import(params,identifier)
    if params[:lr].present? && params[:lr][:number].kind_of?(Array) && params[:lr][:number].uniq.size > 25
      raise APIError.new(message: "Too many Numbers requested. Please request for less or equal to 25 Numbers", status: APIError::RecordInvalid, code: "API00052")
    end

    if current_company.is_a?(ServiceProvider)
      raise APIError.new(message: "Shipper is Mandatory", status: APIError::RecordInvalid) if params[:lr][:shipper_id].blank? && params[:lr][:shipper_code].blank? && params[:lr][:shipper_company_group].blank?
    else
      raise APIError.new(message: "Service Provider is Mandatory", status: APIError::RecordInvalid) if params[:lr][:service_provider_id].blank? && params[:lr][:service_provider_code].blank?
    end

    unless identifier.present?
      #raise APIError.new(message: "POD recorded date or Lr Date is Mandatory", status: APIError::RecordInvalid) if !validate_required_date(params[:lr])
      validate_date_range(params[:lr])
    end
  end

  def validate_required_date(lr_params)
    get_pod_event_at_range(lr_params).compact.present? || lr_params[:ready_for_pickup_at].present? ||
    get_ready_for_pickup_at_range(lr_params).compact.present? || lr_params[:pod_recorded_at].present?
  end

  def validate_date_range(lr_params)
    from_time, to_time = get_pod_event_at_range(lr_params).compact.presence || get_ready_for_pickup_at_range(lr_params).compact.presence
    if (from_time.present? && to_time.blank?) || (from_time.blank? && to_time.present?)
      raise APIError.new(message: "Please enter valid Date Range", status: APIError::RecordInvalid)
    end
    if from_time.present? && to_time.present? && (to_time.to_date - from_time.to_date).to_i > REPORT_DATE_RANGE
      raise APIError.new(message: "Date Range should not have a difference of more than 31 days", status: APIError::RecordInvalid)
    end
  end

  def get_pod_event_at_range(lr_params)
    return if lr_params.blank?
    from_time = lr_params[:from_pod_recorded_at].presence || ""
    to_time = lr_params[:to_pod_recorded_at].presence || ""
    [convert_value(from_time, :datetime).try(:beginning_of_day), convert_value(to_time, :datetime).try(:end_of_day)]
  end

  def get_ready_for_pickup_at_range(lr_params)
    return if lr_params.blank?
    from_time = lr_params[:from_ready_for_pickup_at].presence || ""
    to_time = lr_params[:to_ready_for_pickup_at].presence || ""
    [convert_value(from_time, :datetime).try(:beginning_of_day), convert_value(to_time, :datetime).try(:end_of_day)]
  end

  def get_params_for_query(params,company)
    get_shipper(params,company) if params[:lr].present?
    if params[:lr].present? && params[:lr][:from_ready_for_pickup_at].present? && params[:lr][:to_ready_for_pickup_at].present?
      params[:lr][:from_ready_for_pickup_at], params[:lr][:to_ready_for_pickup_at] = get_ready_for_pickup_at_range(params[:lr]).map(&:to_s)
    end
    return params if params[:lr].blank? || (params[:lr][:consignor_address_code].blank? && params[:lr][:consignee_address_code].blank?)
    if params[:lr][:consignor_address_id].blank? && params[:lr][:consignor_address_code].present?
      params[:lr][:consignor_address_id] = get_facility_id_by(params[:lr][:consignor_address_code],params)
      raise APIError.new(message: "Consignor Address is Not Valid", status: APIError::RecordInvalid) if params[:lr][:consignor_address_id].blank?
    end
    if params[:lr][:consignee_address_id].blank? && params[:lr][:consignee_address_code].present?
      params[:lr][:consignee_address_id] = get_facility_id_by(params[:lr][:consignee_address_code],params)
      raise APIError.new(message: "Consignee Address is Not Valid", status: APIError::RecordInvalid) if params[:lr][:consignee_address_id].blank?
    end
    params
  end

  def get_shipper(params,company)
    params[:lr][:shipper_id] = company.get_customer_id_for(params[:lr][:shipper_code], nil) if params[:lr][:shipper_code].present?
    if params[:lr][:shipper_id].blank?
      shipper_group = params[:lr][:shipper_company_group]
      group_ids = CompanyGroup.where(name: shipper_group, holder_id: company.id, company_type: ['customer',nil,""]).pluck(:id).compact.uniq if shipper_group.present?
      shipper_ids = company.primary_customers.where(company_group_id: group_ids).pluck(:id).compact.uniq if group_ids.present?
      params[:lr][:shipper_id] = shipper_ids
    end
    raise APIError.new(message: "Shipper is Not Valid", status: APIError::RecordInvalid) if params[:lr][:shipper_id].blank? && (params[:lr][:shipper_code].present? || params[:lr][:shipper_company_group].present?)
    params
  end

  def get_facility_id_by(code,params)
    company_for_shipper_or_sp = Company.find_by_id(params[:lr][:shipper_id]) if params[:lr][:shipper_id].present?
    company_for_shipper_or_sp = current_user.company if company_for_shipper_or_sp.blank?
    return nil if company_for_shipper_or_sp.blank?

    facility = company_for_shipper_or_sp.facilities_for(nil, code, nil).last
    company, facility =  company_for_shipper_or_sp.get_customer_and_facility_for(nil, nil, nil, nil, code, nil) if facility.blank?
    facility.try(:id)
  end

  def get_template(options={})
    parent_attributes =  [:number, :id, :invoice_number, :service_provider_name, :shipper_id, :ready_for_pickup_at]
    parent_attributes += [:consignor_facility_code, :consignee_facility_code]

    children =  Hash.new.tap do |h|
                  if options.present?
                  end
                end

    return [parent_attributes, children]
  end

  def get_proc
    Proc.new do |op, rec|
      op[:builder].tag!('pod-document-type', rec.pod_attachment_by_type([params['lr']['pod_document_type']]).try(:document_type))
      op[:builder].tag!('pod-recorded-at', rec.pod_attachment_by_type([params['lr']['pod_document_type']]).try(:created_at))
      op[:builder].tag!('pod-image-url', pod_image_url(rec))
      op[:builder].tag!('actual-delivered-at', TranstechHelper.notify_date(rec.delivery_event_recorded_at))
      op[:builder].tag!('delivered-at', TranstechHelper.notify_date(rec.delivered_at))
    end
  end

  def get_json_for_list(lrs, parent_attributes, children, from_time=nil, to_time=nil)
    Hash.new.tap do |hash|
      hash[:lrs] = lrs.map do |lr|
        lr_hash = lr.as_json(only: {}, methods: parent_attributes, include: children, root: 'lr')
        lr_hash["lr"][:pod_document_type] = check_document_type(lr)
        lr_hash["lr"][:pod_recorded_at] = lr.pod_attachment_by_type([params['lr']['pod-document-type']]).try(:created_at)
        lr_hash[:pod_recorded_at] = lr.pod_events.try(:last).try(:recorded_at)
        lr_hash[:pod_image_url] = pod_image_url(lr)
        lr_hash[:actual_delivered_at] = TranstechHelper.notify_date(lr.delivery_event_recorded_at)
        lr_hash[:delivered_at] = TranstechHelper.notify_date(lr.delivered_at)
        lr_hash
      end
    end
  end

  def pod_image_url(lr)
    pod_doc_param = (request.content_type == 'application/xml') ? params['lr']['pod_document_type'] : params['lr']['pod-document-type']
    image_uri = lr.pod_attachment_by_type([pod_doc_param])&.document&.url
    image_uri.present? ? URI.join(request.url, image_uri) : ""
  end

  def check_document_type(lr)
    pod_types_list = Attachment.document_type_list(lr, [current_user.company.id, nil]).flatten.uniq + [Attachment::EPOD_DOCUMENT_TYPE, Attachment::POD_DOCUMENT_TYPE]
    pod_types_list.include?(params['lr']['pod-document-type']) ? params['lr']['pod-document-type'] : ''
  end
end
