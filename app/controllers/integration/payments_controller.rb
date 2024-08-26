class Integration::PaymentsController < Integration::IntegrationsController

  before_action :authenticate_api_user, except: [:callback]
  MARK_PAID = "mark_paid"
  MARK_PAYOR_PUBLISHED = "mark_payor_published"
  MARK_PAYEE_PUBLISHED = "mark_payee_published"
  MARK_CANCELED = "mark_canceled"
  VALID_FUNCS = [MARK_PAID, MARK_PAYOR_PUBLISHED, MARK_PAYEE_PUBLISHED, MARK_CANCELED]
  CREATE_ROOT_NODE_NAME="payment"
  before_action :only => [:record, :mark, :payment_modes, :mark_as_completed] {|c| c.api_authorize_filter(:execute_payment_manage_apis) }
  before_action :only => [:list, :payment_status] {|c| c.api_authorize_filter([:execute_payment_view_apis, :execute_payment_manage_apis]) }

  def callback
    #Using :id which is expected to class_name equivalent. For example ccavenue_payment_integration

    klass = TranstechHelper.get_class(params[:id].camelize) if params[:id].present?
    raise APIError.new(message: "Bad request", status: APIError::RecordInvalid) unless klass.present?

    attrs = klass.callback(params)
    raise APIError.new(message: "Unable to identify payment id", status: APIError::RecordInvalid) unless attrs[:id].present?

    ### Following is always going to be risk. Need to find how to mitigate it. :)
    payment = Payment.find(attrs[:id])
    pg_payment = payment.pg_payment
    ## Following should not happen. Payment integration impl should take but adding as precautionary
    raise APIError.new(message: "Unable to identify payment", status: APIError::RecordInvalid) unless payment.present? && pg_payment.present? && pg_payment.payment_tid&.impl_class == klass.class_name
    Payment.transaction do
      if payment.can_create_payment_failed_event?(attrs[:pg_status])
        payment.create_payment_failed_event(attrs)
      else
      pg_payment.update_attributes!(callback_message: attrs[:callback_message], pg_status: attrs[:pg_status])
      payment_status = klass.payment_status(attrs[:pg_status])
      payment.status = payment_status if payment_status.present?
      payment.active = false if payment_status == Payment::STATUS_CANCELED
      payment.save!
      end
    end
    status  = 202
    response = {payment: "accepted"}
    respond_to do |format|
      format.xml  { render xml: response,   status: status  }
      format.json { render json: response, status: status }
      format.all  { render text: "accepted", status: status }
    end
  end

  def payment_modes
    chargeable = get_chargeable_for_payment_modes(params[:chargeable_type], params[:chargeable_id])
    payment_tids = (current_user.primary_facility&.payment_tids || []).map{|tid| [tid.name, tid.id]}
    payment_modes = Payment.payment_modes_for_chargeable(current_company.id, "Receipt", false, payment_tids&.present?)    #Assuming this will not be used for charging wallet
    payee_payment_accounts = chargeable&.payee_payment_accounts(current_user).reject{|p| p[1] == 0} || []
    payor_payment_accounts = chargeable&.payor_payment_accounts(current_user).reject{|p| p[1] == 0} || []
    ledgers = chargeable.is_a?(Ledger) ? [] : chargeable&.ledgers(current_company) || []
    payment_modes.reject!{|pm|  (pm[:system_payment_mode] == "NEFT" && (!payee_payment_accounts.present? || !payor_payment_accounts.present?)) ||
                                  (pm[:system_payment_mode] == "Wallet" && !ledgers.present?)}
    resp = {payment_modes: payment_modes, payee_payment_accounts: payee_payment_accounts, payor_payment_accounts: payor_payment_accounts, wallets: ledgers, payment_tids: payment_tids}
    respond_to do |format|
      format.xml  { render xml: resp.to_xml }
      format.json { render json: resp }
    end

  end

  def payment_status
    payment = Payment.find(params[:id])
    raise APIError.new("Payment not found", status: APIError::RecordInvalid) unless [payment.payor_id, payment.payee_id].include?(current_company_id)
    if  payment.pg_payment.present? && !payment.paid?
      payment.check_pg_status
      payment.reload
    end
    respond_to do |format|
      format.xml  { render xml: payment.print_xml }
      format.json { render json: Hash.from_xml(payment.print_xml).to_json }
    end
  end

  def record
    raise APIError.new(message:"Parameters to create payment is misisng", status: APIError::RecordInvalid) if params.blank? || params[CREATE_ROOT_NODE_NAME].blank?
    payment_params = params[CREATE_ROOT_NODE_NAME]
    payment_params['type'] = validated_type(payment_params['type'])
    payment_params['status'] = payment_params['status'].present? ? Payment::PAYMENT_STATUSES.detect{|s| s.downcase == payment_params['status']&.downcase} : Payment::STATUS_PAID
    raise APIError.new(message: "Invalid status", status: APIError::RecordInvalid) unless payment_params['status'].present?
    payment_params['payment_date'] = validated_datetime(payment_params['payment_date'], "payment_date") || DateTime.now
    payment_params['payment_mode'] = payment_params['payment_mode'].present? ? Payment.payment_modes('PaymentModeType', current_company, payment_params['type']).detect{|pm| pm.downcase == payment_params['payment_mode']&.downcase} : 'Cash'
    raise APIError.new(message: "Invalid payment_mode", status: APIError::RecordInvalid) unless payment_params['payment_mode'].present?
    payment_params['system_payment_mode'] = Payment.payment_mode_by_name('PaymentModeType', current_company, payment_params['payment_mode']).try(:reference_1)
    payment_params['payment_type'] = payment_params['payment_type'].present? ? Payment::PAYMENT_TYPES.detect{|pt| pt.downcase == payment_params['payment_type']&.downcase} : nil
    raise APIError.new(message: "Invalid payment_type" , status: APIError::RecordInvalid) unless payment_params['payment_type'].present?

    chargeable = get_chargeable(payment_params['chargeable_type'], payment_params['chargeable_id'])
    raise APIError.new(message: "Invalid chargeable", status: APIError::RecordInvalid) unless chargeable.present?

    case
    when chargeable.is_a?(Invoice)
      if (payment_params['type'] == "receipt" && chargeable.vendor_id != current_company.id ) || (payment_params['type'] == "payment" && chargeable.customer_id != current_company.id)
        raise APIError.new(message: "Invoice / type mismatch", status: APIError::RecordInvalid)
      end
    end
    if payment_params['system_payment_mode'] == "NEFT"
      payment_params['payor_payment_account_id'] = chargeable&.valid_payor_payment_account_number(payment_params["payor_payment_account_number"])&.id
      raise APIError.new(message: "Unable to get payor payment accounts" , status: APIError::RecordInvalid) if payment_params['payor_payment_account_id'].blank?
      payment_params['payee_payment_account_id'] = chargeable&.valid_payee_payment_account_number(payment_params["payee_payment_account_number"])&.id
      raise APIError.new(message: "Unable to get payee payment accounts" , status: APIError::RecordInvalid) if payment_params['payee_payment_account_id'].blank?
    else
      payment_params.remove!('payor_payment_account_id', 'payee_payment_account_id')
    end

    if payment_params['system_payment_mode'] == "Wallet"
      ledgers = chargeable.ledgers_objs(current_company)
      payment_params['ledger_id'] = ledgers&.detect{|l| l.ledger_name == payment_params['wallet_name'] &&  l.ledger_type ==  payment_params['payment_mode']}&.id
      raise APIError.new(message: "Unable to get wallet accounts" , status: APIError::RecordInvalid) if payment_params['ledger_id'].blank?
    else
      payment_params.remove!('ledger_id')
    end
    payment_params.remove!('payor_company_code', 'payee_company_code', 'chargeable_id', 'chargeable_type', 'payor_payment_account_number',
                            'payee_payment_account_number', 'wallet_name', 'type')
    payments_params = {'payments'=> payment_params}
    resp = chargeable.update_payments(payments_params) ? {message: "Successfully recorded payment / receipt" } : {message: "Unable to record payment / receipt - #{chargeable.errors&.full_messages&.join(';')}" }

    respond_to do |format|
      format.xml  { render xml: resp.to_xml }
      format.json { render json: resp }
    end
  end

#
# Example for list api
# {
#    "type": "receipt",
#    "status": [ "canceled", "to_be_paid"],
#    "start_date":"2019-04-22",
#    "end_date": "2019-04-25",
#    "payment_mode" : ["NEFT" , "Cash"],
#    "payor_company_name": "SL", 
#    "payor_published": false
# }

  def list
    type = validated_type(get_param(params, :type))
    query = type == 'receipt' ? current_user&.company&.receipts : current_user&.company.payments

    start_date = validated_datetime(get_param(params, :start_date), "start_date").presence || 1.month.ago
    end_date = validated_datetime(get_param(params, :end_date), "end_date")&.end_of_day.presence || DateTime.now.end_of_day
    query = query.where('payment_date > ? and payment_date < ?', start_date, end_date) if !params[:id].present? #Ignoring date check if id is present.
    
    query = status_query(validated_status(get_param(params, :status)), query) if !params[:id].present?  #Ignoreing status check if id is present.

    query = add_criteria_filter(Payment, modify_payment_params(params, type), query) if params.present?

    page = (params[:page].blank? || params[:page].to_i <= 0) ? 1 : params[:page].to_i #paging support
    payments = query.order('id ASC').paginate(page: page, per_page: INTEGRATION_MAX_RECORDS).preload(:payee, :payor, :payee_payment_account, :payment_entity).all

    if payments.present?
      respond_to do |format|
        format.xml  { render xml: apply_template(payments.to_xml(only: {}, methods: list_api_op_methods, root: type == 'receipt' ? 'receipts' : 'payments' ))}
        format.json { render json: Hash.new.tap{ |h| h[:payments] = payments.as_json(only: {}, methods: list_api_op_methods, root: type == 'receipt' ? 'receipt' : 'payment' ) }.to_json }
      end
    else
      respond_to do |format|
        format.xml  { render xml: {}.to_xml(root: type == 'receipt' ? 'receipts' : 'payments') }
        format.json { render json: { type == 'receipt' ? 'receipts' : 'payments' => []}.as_json }
      end
    end
  end

# Example for mark api
# {
#    "type": "receipt",
#    "func": [  "mark_payee_published", "mark_paid"],
#    "shipx_payment_reference": ["1904231156067309673", "1904251009349699993"]
#    
# }

  def mark
    #Two funcs supported for list of shipx id or shipx payment reference
    type = validated_type(get_param(params, :type))
    shipx_payment_references = [get_param(params, :shipx_payment_reference)].flatten.compact
    ids = [get_param(params, :id)].flatten.compact
    if (!shipx_payment_references.present? && !ids.present?) || (shipx_payment_references.present? && ids.present?)
      raise APIError.new(message: "Either shipx_payment_reference or id should be present", status: APIError::RecordInvalid, code: "API000081")
    end
    funcs = validated_update_funcs(get_param(params, :func))

    search_field = shipx_payment_references.present? ?  :shipx_Payment_reference : :id
    search_array = shipx_payment_references.present? ? shipx_payment_references : ids

    if search_array.size > 100
      raise APIError.new(message: "#{search_field.to_s} should not contain more than 100 elements", status: APIError::RecordInvalid, code: "API000051")
    end

    query = funcs.include?(MARK_PAID) ? base_sql_stmt_update(type, search_field, search_array).where(active: true) : base_sql_stmt_update(type, search_field, search_array)
    query = query.where("status <> \"#{Payment::STATUS_PAID}\"") if funcs.include?(MARK_CANCELED)
    result = query.pluck(search_field)
    if ( search_array - result ).present?
      if funcs.include?(MARK_PAID) || funcs.include?(MARK_CANCELED)
        raise APIError.new(message: "API was unsuccessful. Either records were not found or status cannot be changed- #{search_field.to_s}: #{search_array - result} ", status: APIError::RecordNotFound, code: "API000081")
      else
        raise APIError.new(message: "API was unsuccessful. Records Not found- #{search_field.to_s}:  #{search_array - result} ", status: APIError::RecordNotFound, code: "API000081")
      end
    end

    update_response = base_sql_stmt_update(type, search_field, search_array).update_all(update_hash(funcs))

    if update_response 
      payments = base_sql_stmt_update(type, search_field, search_array).order('id ASC').includes(:payee, :payor, :payee_payment_account).all
      if payments.present?
        respond_to do |format|
          format.xml  { render xml: apply_template(payments.to_xml(only: {}, methods: list_api_op_methods, root: type == 'receipt' ? 'receipts' : 'payments' ))}
          format.json { render json: Hash.new.tap{ |h| h[:payments] = payments.as_json(only: {}, methods: list_api_op_methods, root: type == 'receipt' ? 'receipt' : 'payment' ) }.to_json }
        end
      end
    else
      raise APIError.new(message: "API was unsuccessful. Please contact Shipx Support" , status: API::SystemError, code: "API000001")
    end
  end

  def mark_as_completed
    payment_params = params[CREATE_ROOT_NODE_NAME]
    payment_params['type'] = validated_type(payment_params['type'])

    shipx_payment_reference = payment_params["shipx_payment_reference"]
    id = payment_params["id"]

    if !shipx_payment_reference.present? && !id.present?
      raise APIError.new(message: "Either shipx_payment_reference or id should be present", status: APIError::RecordInvalid, code: "API000081")
    end

    payment_params['is_completed'] = (payment_params['mark_as_completed'] == true || ['y', 'yes'].include?(payment_params['mark_as_completed'].to_s.try(:downcase)))? true : false
    raise APIError.new(message: "Pass true/y/yes to the field mark_as_completed to mark payment as completed", status: APIError::RecordInvalid, code: "API000081") unless payment_params['is_completed']

    base_stmt = payment_params['type'] == 'receipt' ? current_user&.company&.receipts.where(active: true) : current_user&.company.payments.where(active: true)
    payment   = base_stmt.where(shipx_payment_reference: shipx_payment_reference).last if shipx_payment_reference.present?
    payment   = base_stmt.where(id: id).last if shipx_payment_reference.blank? && id.present?

    if payment.blank? || payment.status != Payment::STATUS_PAID
      raise APIError.new(message: "The record has either not been found or has not been paid", status: APIError::RecordNotFound, code: "API000081")
    end

    if payment.is_completed?
      raise APIError.new(message: "Payment already completed.", status: APIError::RecordNotFound, code: "API000081")
    end

    resp = payment.mark_as_completed(current_user) ? {message: "Successfully updated payment / receipt" } : {message: "Unable to update payment / receipt - #{payment.errors&.full_messages&.join(';')}" }
    respond_to do |format|
      format.xml  { render xml: resp.to_xml }
      format.json { render json: resp }
    end
  end

  private

  def get_param(params, param_name)
    params[param_name].presence || params[:payment][param_name]
  end

  def get_chargeable(chargeable_type, chargeable_id)
    raise APIError.new(message: "chargeable_type and chargeable_id is mandatory", status: APIError::RecordInvalid, code: "API000001") if chargeable_type.blank? || chargeable_id.blank?
    case chargeable_type.downcase
    when "invoice"
      chargeable = Invoice.find(chargeable_id)
      return chargeable if chargeable.present? && current_user.has_access?(chargeable)
    else
      raise APIError.new(message: "Only chargeable_type supported is invoice", status: APIError::RecordInvalid, code: "API000001")
    end
  end

  def get_chargeable_for_payment_modes(chargeable_type, chargeable_id)
    raise APIError.new(message: "chargeable_type and chargeable_id is mandatory", status: APIError::RecordInvalid, code: "API000001") if chargeable_type.blank? || chargeable_id.blank?
    case chargeable_type.downcase
    when "invoice"
      chargeable = Invoice.find(chargeable_id)
      return chargeable if chargeable.present? && current_user.has_access?(chargeable)
    when "transportorder", "lr"
      chargeable = TransportOrder.find(chargeable_id)
      return chargeable if chargeable.present? && current_user.has_access?(chargeable)
    else
      raise APIError.new(message: "Chargeable Type Not supported", status: APIError::RecordInvalid, code: "API000001")
    end
  end


  def base_sql_stmt_update(type, search_field, search_array)
    base_stmt = type == 'receipt' ? current_user&.company&.receipts : current_user&.company.payments
    base_stmt = base_stmt.where(search_field => search_array)
  end

  def update_hash(funcs)
    Hash.new.tap do |h| 
      h[:payor_published] = true if funcs.include?(MARK_PAYOR_PUBLISHED)
      h[:payee_published] = true if funcs.include?(MARK_PAYEE_PUBLISHED)
      h[:status] = 'paid' if funcs.include?(MARK_PAID)
      h[:active] = false if funcs.include?(MARK_CANCELED)
      h[:updated_at] = DateTime.now()
      h[:updater_id] = current_user.id
    end
  end

  def modify_payment_params(_params, type)
    params = _params[:payment]
    params[:payor_id] = Company.find_by_code(_params[:payor_company_code])&.id if _params[:payor_company_code].present? && type == "receipt"
    params[:payee_id] = Company.find_by_code(_params[:payee_company_code])&.id if _params[:payee_company_code].present? &&  type == "payment"
    params[:id] = _params[:id] if !_params[:id].nil?
    return params.slice(:payor_id, :payee_id, :payee_published, :payor_published, :payment_mode, :payment_type, :id)
  end
  def list_api_op_methods 
    [:id, :shipx_payment_reference, :amount, :tds_amount, :tds_percentage, :sequence_number, :notes, 
     :payor_company_name, :payor_company_code, :payee_company_name, :payee_company_code,
     :payment_date, :payment_type, :display_status, :payment_mode,
     :reference_1, :reference_2, :reference_3,
     :reference_1_name, :reference_2_name, :reference_3_name,
     :payor_published, :payee_published, :payment_entity_type, :payment_entity_number, :payment_entity_id,
     :payment_entity_customer_facility_code, :payment_entity_customer_facility_id, :payment_entity_vendor_facility_code, :payment_entity_vendor_facility_id,
     :payment_entity_invoice_group
   ]
  end
  
  def validated_update_funcs(_func)
    raise APIError.new(message: "At least one func should be provided", status: APIError::RecordInvalid, code: "API000080") unless _func.present?
    funcs = [_func]&.compact&.flatten&.map(&:downcase)&.uniq
    raise APIError.new(message: "Invalid Func. Allowed funcs are #{VALID_FUNCS.to_s}", status: APIError::RecordInvalid, code: "API000081") if (funcs - VALID_FUNCS).present? 
    raise APIError.new(message: "Either #{MARK_PAID} or #{MARK_CANCELED} should be used", status: APIError::RecordInvalid, code: "API000081") if !([MARK_PAID, MARK_CANCELED] - funcs).present?
    funcs 
  end

  def validated_boolean(bool, field_name)
    return unless bool.present?
    if bool&.to_s&.downcase == "true"
      return true
    elsif bool&.to_s&.downcase == "false"
      return false
    else 
      railse APIError.new(message: "Invalid Type. Allowed types are true, false for #{field_name}", status: APIError::RecordInvalid, code: "API000081") 
    end
  end
      
     
  def validated_type(_type)
    raise APIError.new(message: "Payment Type is mandatory", status: APIError::RecordInvalid, code: "API00080") if !_type.present?
    _type = _type&.downcase if _type.is_a?(String)
    raise APIError.new(message: "Invalid Type. One of [receipt, payment] is allowed." , status: APIError::RecordInvalid, code: "API00081") if !['receipt', 'payment'].include?(_type) || !_type.is_a?(String)
    _type
  end

  def validated_datetime(datetime, field_name)
    return unless datetime.present? && datetime.is_a?(String)
    begin
      return Time.parse(datetime)
    rescue ArgumentError => e
      raise APIError.new(message:"Invalid Date Format for #{field_name}. Try YYYY-MM-DD", status: APIError::RecordInvalid, code: "API00002") 
    end
  end

  def validated_status(_status)
    status = [_status]&.compact&.flatten&.map(&:downcase)&.uniq
    raise APIError.new(message: "Invalid status. Allowed status are to_be_paid, paid, canceled", status: APIError::RecordInvalid, code: "API00081") if (status - Payment::PAYMENT_STATUSES ).present?
    status
  end

  def status_query(status, query)
    case
    when (status.size == 2 &&  !status.include?('canceled')) || status.size == 0
      ## Sending only active if no status is asked or when both status to_be_paid and paid is asked
      query = query.where(active: true)
    when status.size == 2 && status.include?('canceled')
      query = query.where('(active = false or status = ?)', (status - ['canceled']).first)
    when status.size == 1 &&  status.include?('canceled')
      query = query.where(active:false)
    when status.size == 1 && !status.include?('canceled')
      query = query.where(active:true, status: status)
    else
      # IF status size is 3, no filter required. send everything
    end
    query    
  end
end
