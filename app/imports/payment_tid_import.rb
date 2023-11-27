class PaymentTidImport < BaseImport
  FIELDS = {  'name'                   => {:title=>'name', :mandatory=>true,:primary=>true},
              'payment_account_id'     => {:title=>'payment_account',:modifier=> proc{|i,x,v| i.get_payment_account_id(x)}},
              'impl_class'             => {:title=>'impl_class',mandatory: true},
              'company_id'             => {:modifier=>proc{|i,x,v| i.creator_company_id}}
           }

  CONFIG = { model:                 PaymentTid,
            type:                   :transaction,
            dynamic_fields:         true,
            dbaction:               :create_or_update,
            custom_update_action:   :upload_payment_tid
           }

  def get_payment_account_id(account_number)
   creator_company.self_and_facilities_payment_accounts.map{|h| h[:payment_account]}.flatten.uniq.compact.
	   detect{|pa| pa.account_number == TranstechHelper.sanitize_xlsx_str(account_number.to_s) && pa.active? }&.id
  end

  def upload_payment_tid(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    raise APIError.new(message: "Invalid Impl class", status: APIError::RecordInvalid) unless attrs[:impl_class].in?(Payment::AVAILABLE_IMPLEMENTATIONS)
    data = process_config_data(attrs)
    create_payment_tid(attrs,data)
  end

  def process_config_data(attrs)
    new_hash = {}
    attrs.map do |k,v|
      next unless k.to_s.starts_with?("Config.")
      key = k.to_s.gsub(/^Config\./, "")
      santized_key = key&.sanitize_for_xml_json_key!
      new_hash[santized_key] = v if santized_key.present?
    end
    new_hash
  end

  def create_payment_tid(attrs,data)
    default_config = PaymentTid.default_config_for(attrs[:impl_class])
    payment_tid = PaymentTid.new
    payment_tid.name = attrs[:name]
    payment_tid.impl_class = attrs[:impl_class]
    payment_tid.company_id = attrs[:company_id]
    payment_tid.payment_account_id = attrs[:payment_account_id]
    payment_tid.config = default_config.empty? ? data : default_config.with_indifferent_access.merge(data.slice(*default_config.with_indifferent_access.keys))
    payment_tid.save!
  end
        
end
