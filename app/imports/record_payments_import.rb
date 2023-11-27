class RecordPaymentsImport < BaseImport
  FIELDS = { 'shipx_payment_reference'    => {:title=> 'payment_reference_ids',:mandatory=>true,:primary=>true},
             'payment_mode'               => {:title=> 'payment_mode',:mandatory=>false, :primary=>false},
             'amount'                     => {:title=> 'amount'},
             'ref1'                       => {:cname=> 'ref1', :title=> 'payment_account'},
             'ref2'                       => {:cname=> 'ref2', :title=> 'bank_name'},
             'ref2_issued'                => {:cname=> 'ref2', :title=> 'issued_by'},
             'ref3'                       => {:cname=> 'ref3', :title=> 'bank_reference'},
             'payment_date'               => {:title=> 'payment_date'},
             'payor_payment_account_id'   => {:title=> 'payor_account'},
             'payee_payment_account_id'   => {:title=> 'payee_account'},
             'wallet_name'                => {:title=> 'wallet_name'},
             'transactionid'              => {:title=> 'transactionid'},
             'upiid'                      => {:title=> 'upiid'},
             'current_user_id'            => {modifier: proc{|i,x,v| i.file_upload_user_id}}
           }

  CONFIG = { model:                  Payment, 
             type:                   :transaction, 
             dbaction:               :update,
             custom_update_action:   :update_payment
             }


  def update_payment(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    identifiers = attrs['shipx_payment_reference'].split(',')

    identifiers.each do |identifier|
      identifier = Payment.where("payor_id = ?  OR payee_id = ?", current_user.company, current_user.company).where(:shipx_payment_reference => identifier).first
      validate_payment_attrs(attrs, identifier, current_user)

      get_attributes(attrs, identifier)     
      identifier.update_payment_attrs(attrs)
    end
  end

  def get_attributes(attrs, identifier)
      attrs['payment_mode'] = attrs['payment_mode'].presence || identifier.payment_mode
      attrs['amount'] = attrs['amount'].presence || identifier.amount   
      attrs['status'] = Payment::STATUS_PAID
      attrs['payment_date'] = attrs['payment_date'].presence || Time.now
      if attrs['payor_payment_account_id'].present? && attrs['payee_payment_account_id'].present?
         attrs['payor_payment_account_id'] = get_payor_payment_account_id(identifier, attrs['payor_payment_account_id'])
         attrs['payee_payment_account_id'] = get_payee_payment_account_id(identifier, attrs['payee_payment_account_id'])
      else
        attrs['payor_payment_account_id'] = identifier.payor_payment_account_id
        attrs['payee_payment_account_id'] = identifier.payee_payment_account_id
      end
      if attrs['wallet_name'].present? && attrs['payment_mode'].present? && attrs['payment_mode'].to_s.strip.downcase == "wallet"
        attrs['ledger_id'] = get_ledger_id(identifier, attrs)
      end
      attrs['ref1'] = attrs['ref1'].presence || identifier.ref1
      attrs['ref2'] = attrs['ref2'].presence || attrs['ref2_issued'].presence || identifier.ref2
      attrs['ref3'] = attrs['ref3'].presence || identifier.ref3
      if attrs['transactionid'].present?
        attrs['ref1'] = attrs['transactionid']
      end
      if attrs['upiid'].present?
        attrs['ref2'] = attrs['upiid'] 
      end
  end

  def current_user
    return nil unless file_upload_user_id.present?
    @current_user ||= User.find_by_id(file_upload_user_id)
  end

  def current_company
    @current_company ||= current_user.try(:company)
  end

  def get_ledger_id(identifier, attrs)
    ledgers = Ledger.where(ledger_name: attrs["wallet_name"], ledger_type:  attrs["payment_mode"])
    raise APIError.new(message: "Wallet is not Valid", status: APIError::RecordInvalid) unless ledgers.present? 
    raise APIError.new(message: "More Wallet is found with the name given.", status: APIError::RecordInvalid) if ledgers.size > 1  
    
    ledger = ledgers.first
    raise APIError.new(message: "Wallet Name and Payment Mode not needed", status: APIError::RecordInvalid) if identifier.payment_entity.is_a?(Ledger)  
    raise APIError.new(message: "Wallet is not Valid/Active", status: APIError::RecordInvalid) unless current_company&.customers.include?(ledger.ledgerable) || current_company&.vendors.include?(ledger.ledgerable) || current_company&.drivers.include?(ledger.ledgerable) || ledger.active?
    raise APIError.new(message: "Not allowed as exceeds current balance ", status: APIError::RecordInvalid) if attrs["amount"].to_f > ledger.current_balance.to_f
    raise APIError.new(message: "Not allowed. Low Balance" , status: APIError::RecordInvalid) if ledger.current_balance.to_f - attrs["amount"].to_f < ledger.min_balance.to_f
    return ledger.id
  end

  def get_payor_payment_account_id(identifier, account_number)
    identifier&.payment_entity&.valid_payor_payment_account_number(account_number).try(:id)
  end

  def get_payee_payment_account_id(identifier, account_number)
    identifier&.payment_entity&.valid_payee_payment_account_number(account_number).try(:id)
  end


  def validate_payment_attrs(attrs, identifier, current_user)   
    raise APIError.new(message: "Permission required to mark payment as PAID", status: APIError::RecordInvalid) unless current_user.has_privilege?(:record_payments)
    raise APIError.new(message: "Invalid Payment Reference", status: APIError::RecordInvalid) unless identifier.present? 
    raise APIError.new(message: "Payment Reference is not Active.", status: APIError::RecordInvalid) unless identifier.active? 
    raise APIError.new(message: "Payment Done Already", status: APIError::RecordInvalid) if identifier.paid? 

    type = get_payment_mode_types_applicable_for(identifier&.payment_entity, current_company) if identifier.present?
    payment_mode = Payment.payment_modes('PaymentModeType', current_company, type).detect{|pm| pm.downcase == TranstechHelper.sanitize_xlsx_str(attrs['payment_mode']).to_s.strip.downcase} if attrs['payment_mode'].present?
    raise APIError.new(message: "Invalid Payment Mode!", status: APIError::RecordInvalid, code: "API00015") if attrs['payment_mode'].present? && payment_mode.blank?
    attrs['system_payment_mode'] = Payment.payment_mode_by_name('PaymentModeType', current_company, payment_mode).try(:reference_1) if payment_mode.present?
    if attrs['system_payment_mode'].present? && attrs['system_payment_mode'] == "NEFT"
       raise APIError.new(message: "Payor/Payee Account must be specified for NEFT transaction.", status: APIError::RecordInvalid, code: "API00015") unless attrs['payor_payment_account_id'].present? || attrs['payee_payment_account_id'].present?
       raise APIError.new(message: "Payor/Payee Account is not Valid.", status: APIError::RecordInvalid, code: "API00015") unless get_payor_payment_account_id(identifier, attrs['payor_payment_account_id']).present? && get_payee_payment_account_id(identifier, attrs['payee_payment_account_id']).present?
    end

    identifier_amount = attrs["amount"].presence || identifier.amount
    raise APIError.new(message: "Not allowed as exceeds maximum balance", status: APIError::RecordInvalid) if identifier.payment_entity.is_a?(Ledger) &&  identifier.payment_entity.current_balance.to_f + identifier_amount.to_f > identifier.payment_entity.max_balance.to_f

    amount = attrs['amount'] if attrs['amount'].present?
    raise APIError.new(message: "Amount cannot be more than the originally recorded in the Payment", status: APIError::RecordInvalid, code: "API00015") if amount.to_f > identifier.amount

    date = attrs['payment_date'] if attrs['payment_date'].present?
    raise APIError.new(message: "Date cannot be in Future.", status: APIError::RecordInvalid, code: "API00015") if  attrs['payment_date'].present? && date > Time.now
  end

  def get_payment_mode_types_applicable_for(chargeable, current_company)
    return "Receipt"  if is_receipts?(chargeable, current_company)
    return "Payment"  if is_payment?(chargeable, current_company) && !is_receipts?(chargeable, current_company)
  end

  def is_payment?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this any screen related to ledger
    if chargeable.is_a?(Invoice)
     chargeable.send(:vendor_payment?, current_company)
    else
      [chargeable.shipper_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

  def is_receipts?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this in any screen related to ledger
    if chargeable.is_a?(Invoice)
       chargeable.send(:customer_invoice?, current_company)
    else
      [chargeable.service_provider_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

end