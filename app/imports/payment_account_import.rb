class PaymentAccountImport < BaseImport

  FIELDS = { 'account_name'                 => {title: 'Account Holder Name'},
             'account_number'               => {title: 'Account Number', mandatory: true},
             'account_provider_identifier'  => {title: 'Account Provider Code(IFSC)' },
             'account_provider_name'        => {title: "Bank Name",modifier: proc{|i,x,v| i.get_bank_name(v['account_provider_identifier'])} },
             'account_provider_description' => {title: 'Branch Name', modifier: proc{|i,x,v| i.get_branch(v['account_provider_identifier'])} },
             'payment_account_type'         => {title: 'Payment Account Type'},
             'facility_code'                => {title: 'Facility'},
             'driver_number'                => {title: 'Driver Mobile Number'},
             'payment_account_entity_type'  => {title: "Entity Type(Self or Company/Vendor/Customer/Driver)", mandatory: true},
             'payment_account_entity_id'    => {title: 'Vendor/Customer Name', modifier: proc{|i,x,v| i.get_entity_id(v['payment_account_entity_type'], v['facility_code'], v['driver_number'],v,x) } },
             'phone_no'                     => {title: 'Mobile No', modifier: proc{|i,x,v| i.normalize_phone(x)} },   
             'active'                       => {title: "Active",modifier: proc{|i,x,v| i.default_value(x)},  type: :boolean },
             'can_pay_from'                 => {title: "Account for payment", modifier: proc{|i,x,v| i.default_value(x)}, type: :boolean},
             'can_receive_into'             => {title: "Account for Receipt", modifier: proc{|i,x,v| i.default_value(x)}, type: :boolean }


  }

  CONFIG = {
    model: PaymentAccount,
    type:  :master,
    custom_update_action: :create_payment_account
  }

  def create_payment_account(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields, "facility_code", "driver_number").with_indifferent_access

    validate(attrs[:payment_account_entity_type],attrs[:payment_account_entity_id])

    account = PaymentAccount.where(account_number: attrs[:account_number], payment_account_entity_id: attrs[:payment_account_entity_id]).first

    if account.present?
      attrs[:account_provider_identifier] = account.try(:account_provider_identifier) unless attrs[:account_provider_identifier].present?
      attrs[:account_provider_name] = account.try(:account_provider_name) unless attrs[:account_provider_name].present?
      attrs[:account_provider_description] =account.try(:account_provider_description) unless attrs[:account_provider_description].present?
      attrs[:payment_account_type] = account.try(:payment_account_type) unless attrs[:payment_account_type]

      
      attrs.delete_if{|k,v| v.blank? unless v == false }

      acc = account.update_attributes!(attrs)
      raise ShipxsException.new(acc.errors.full_messages.join(","), self) if (acc.present? && !acc )
    else
      payment_acc = PaymentAccount.new(attrs) 
      payment_acc.save!
      payment_acc.generate_payment_account_event({event_type: Event::PAYMENT_ACCOUNT_CREATED, description: "Payment account created." }, current_user)
    end
  end

  def get_entity_id(entity_type, facility, driver_number, values, name)
    if entity_type.present? 
      if entity_type.downcase == "vendor"
        entity= creator_company.vendors.find_by_code(name) || creator_company.vendors.find_by_name(name) || creator_company.vendors.find_by_id(name) if name.present?
        entity = entity.facilities.find_by_code(facility) || entity.facilities.find_by_name(facility) || entity.facilities.find_by_id(facility) if facility.present? && entity.present?
      elsif entity_type.downcase == "customer"
        entity = creator_company.customers.find_by_code(name) || creator_company.customers.find_by_name(name) || creator_company.customers.find_by_id(name) if name.present?
        entity = entity.facilities.find_by_code(facility) || entity.facilities.find_by_name(facility) || entity.facilities.find_by_id(facility) if facility.present? && entity.present?
      elsif entity_type.downcase  == "self" || entity_type.downcase == "company"
        entity = creator_company
        entity = creator_company.facilities.find_by_code(facility) || creator_company.facilities.find_by_name(facility) ||  creator_company.facilities.find_by_id(facility) if facility.present? && entity.present?
      else
        entity = get_driver(driver_number)
      end
    end
    case entity 
      when ServiceProvider, Shipper then values["payment_account_entity_type"] = "Company"
      when Facility then values["payment_account_entity_type"] = "Facility"
      when Driver then values["payment_account_entity_type"] = "Driver"
    end 
    entity.try(:id)
  end

  def get_driver(mobile_number) 
    number = normalize_phone(mobile_number)
    creator_company.subscribed_drivers.eager_load(:driver).where("drivers.mobile_number = ?" , number).first.try(:driver)
  end

  def get_bank_name(code)
    return nil if code.blank?
    acc_details = CategoryCode.code_objects_for_name(code, "Account Provider Code", creator_company_id).first.try(:reference_1)
  end
  
  def get_branch(code)
    return nil if code.blank?
    acc_details = CategoryCode.code_objects_for_name(code, "Account Provider Code", creator_company_id).first.try(:reference_2)
  end

  def default_value(value)
    value.blank? ? true : value
  end

  def current_user
    return nil unless file_upload_user_id.present?
    @current_user ||= User.find_by_id(file_upload_user_id)
  end

  def validate(entity_type, entity_id)
    unless  entity_id.present?
      if entity_type.downcase == "driver"
        raise ShipxException.new("Invalid #{entity_type}",self) 
      elsif entity_type.downcase == "self" || entity_type.downcase == "company" 
        raise ShipxException.new("Invalid facility",self) 
      else
        raise ShipxException.new("Invalid #{entity_type}/facility",self) 
      end
    end
  end

end