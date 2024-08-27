class Integration::InvoicesController < Integration::IntegrationsController

  before_action :authenticate_api_user
  before_action :get_invoice, only: [:published, :detail, :detail_bc]
  before_action :get_invoice_by_id_or_number, only: [:close]
  before_action :only => [:published, :close ] {|c| c.api_authorize_filter(:execute_invoice_manage_apis) }
  before_action :only => [:list, :detail_bc, :detail ] {|c| c.api_authorize_filter([:execute_invoice_manage_apis, :execute_invoice_view_apis]) }


  def list
    invoice_type = params[:invoice_type].try(:downcase)
    validate_for_list_api(params)
    query = case invoice_type
            when CUSTOMER then current_user.company.customer_invoices.external
            when VENDOR then current_user.company.vendor_invoices.external
            when INTERNAL then current_user.company.customer_invoices.internal
            end
    query = query.where('id > ?', params[:last_id].to_i) if params[:last_id].present?

    query = add_criteria_filter(Invoice, modify_invoice_params(params[:invoice]), query) if params[:invoice].present?

    page = (params[:page].blank? || params[:page].to_i <= 0) ? 1 : params[:page].to_i #paging support
    invoices = query.order('id ASC').paginate(page: page, per_page: INTEGRATION_MAX_RECORDS).includes(:vendor, :customer, :vendor_facility, :customer_facility).all
Rails.logger.info "########## invoices returned #{invoices.map(&:number).inspect} #{invoices.map(&:id).inspect}"

    if invoices.present?
      respond_to do |format|
        format.xml  { render xml: apply_template(invoices.to_xml(only: {}, methods: list_api_op_methods, root: 'invoices'))}
        format.json { render json: invoices.to_json(only: {}, methods: list_api_op_methods, root: 'invoices')}
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: 'invoices') }
        format.json { render json: {invoices: []}.as_json }
      end
    end
  end

  def published
    validate_for_published_api(params)
    publish_params = modify_publish_params(params)
    @invoice.update_attributes!(publish_params)

    respond_to do |format|
      format.xml  { render xml: apply_template(@invoice.to_xml(only: {}, methods: modify_api_op_methods, root: 'invoice'))}
      format.json { render json: @invoice.to_json(only: {}, methods: modify_api_op_methods, root: 'invoice')}
    end
  end

  def detail_bc
    invoice_detail_xml, invoice_detail_json = @invoice.get_invoice_xml_and_json(request.url)
    respond_to do |format|
      format.xml {render xml: apply_template(invoice_detail_xml)}
      format.json {render json: invoice_detail_json}
    end
  end

  def detail
    type = @invoice.customer_id == current_company.id ? :vendor : :customer
    respond_to do |format|
      format.xml {render xml: apply_template(@invoice.detail_api_data(type, :xml, request.url))}
      format.json {render json: @invoice.detail_api_data(type, :json, request.url)}
    end
  end

  def close
    type = @invoice.customer_id == current_company.id ? "vendor" : "customer"
    if @invoice.submitted? && @invoice.close!(current_user,type)
      invoice_detail_xml = @invoice.to_xml(:only=>{}, :methods=> [:id, :number, :status], :root=>'invoice')
        respond_to do |format|
          format.xml {render xml: apply_template(invoice_detail_xml)}
          format.json {render json: TranstechHelper.convert_xml_to_json(invoice_detail_xml)}
        end
    else
      raise APIError.new(message: 'Unable to close the invoice', status: APIError::RecordInvalid, code: "API00014")
    end
  end

  private

  def modify_publish_params(params)
    new_param = Hash.new
    party = (params[:to].downcase == 'customer') ? 'publish_to_customer' : 'publish_to_vendor'
    new_param[party] = true
    return new_param
  end

  def modify_invoice_params(params)
    params["vendor_id"] = Company.find_by_code(params['vendor_code']).try(:id) if params['vendor_code'].present? && params[:vendor_id].blank?
    params["customer_id"] = Company.find_by_code(params['customer_code']).try(:id) if params['customer_code'].present? && params[:customer_id].blank?
    params["shipper_id"] = Company.find_by_code(params['shipper_code']).try(:id) if params['shipper_code'].present? && params[:shipper_id].blank?
    params["id"] = params["shipx_reference_number"] if params["shipx_reference_number"].present?
    if params["vendor_invoice_number"].present?
      params["number"] = params["vendor_invoice_number"]
      return params.except("customer_code", "vendor_code", "shipper_code", "shipx_reference_number", "vendor_invoice_number")
    else
      return params.except("customer_code", "vendor_code", "shipper_code", "shipx_reference_number", "vendor_invoice_number", "number")
    end
  end

  def get_invoice
    @invoice = Invoice.find_by_id(params[:id])
    raise APIError.new(message: "Could not find Invoice with ID - #{params[:id]}", status: APIError::RecordInvalid, code: "API00083") if @invoice.blank? || ![@invoice.customer_id, @invoice.vendor_id, @invoice.shipper_id].include?(current_company.id)
  end

  def validate_for_list_api(inv_params)
    validate_invoice_type(inv_params[:invoice_type])
  end

  def validate_invoice_type(invoice_type)
    raise APIError.new(message: "invoice_type is mandatory", status: APIError::RecordInvalid, code: "API00080") if invoice_type.blank?
    raise APIError.new(message: "invalid invoice_type", status: APIError::RecordInvalid, code: "API00081") unless ['customer', 'vendor', 'internal'].include?(invoice_type)
  end

  def validate_for_published_api(inv_params)
    raise APIError.new(message: "'to' input cannot be blank!", status: APIError::RecordInvalid, code: "API00082") if inv_params[:to].blank?
    raise APIError.new(message: "Invalid 'to' input.", status: APIError::RecordInvalid, code: "API00083") if !['customer', 'vendor'].include?(inv_params[:to].downcase)
    raise APIError.new(message: "Invoice is not submitted yet", status: APIError::RecordInvalid, code: "API00083") if @invoice.blank? || !@invoice.submitted?
  end

  def validate_for_detail_api
    ## Add validations if any
  end

  def list_api_op_methods
    [:id, :shipx_reference, :invoice_date, :vendor_invoice_number, :customer_ref_number,
     :vendor_name, :vendor_facility_id, :vendor_facility_code, :vendor_facility_description, :bill_from_facility_name,
     :customer_name, :customer_facility_id, :customer_facility_code, :customer_facility_description, :bill_to_facility_name,
     :invoice_group, :status, :invoice_service_name, :submitted_date,
     :e_invoice_status, :e_invoice_number, :e_invoice_required, :is_shipx_generated_invoice]
  end

  def modify_api_op_methods
    list_api_op_methods + [:publish_to_vendor, :publish_to_customer]
  end

  def get_invoice_by_id_or_number
    if params[:invoice][:id].present?
      @invoice = Invoice.find_by_id(params[:invoice][:id])
    elsif params[:invoice][:number].present? && params[:invoice][:invoice_type] == Invoice::CUSTOMER
      invoices = current_user.employed_by.customer_invoices.where(number: params[:invoice][:number]).where('status <> ?', Invoice::CLOSED).all
      @invoice = invoices.first if invoices.size == 1
    elsif params[:invoice][:number].present? && params[:invoice][:invoice_type] == Invoice::VENDOR
      invoices = current_user.employed_by.vendor_invoices.where(number: params[:invoice][:number]).where('status <> ?', Invoice::CLOSED).all
      @invoice = invoices.first if invoices.size == 1
    end
    raise APIError.new(message: "Could not find valid invoice", status: APIError::RecordInvalid, code: "API00083") if @invoice.blank? || ![@invoice.customer_id, @invoice.vendor_id, @invoice.shipper_id].include?(current_company.id)
  end  

end
