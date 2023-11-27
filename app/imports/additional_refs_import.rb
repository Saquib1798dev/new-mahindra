class AdditionalRefsImport < BaseImport
  FIELDS = { 'service_provider_name'     => {title: 'ServiceProviderName'},
             'service_provider_code'     => {title: 'ServiceProviderCode', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'service_provider_id'       => {modifier: proc{|i,x,v| i.get_vendor_id(v['service_provider_code'], v['service_provider_name'])}},
             'shipper_name'              => {title: 'ShipperName'},
             'shipper_code'              => {title: 'ShipperCode', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'shipper_id'                => {modifier: proc{|i,x,v| i.get_customer_id(v['shipper_code'], v['shipper_name'])}},
             'entity_type'               => {title: 'EntityType', modifier: proc{|i,x,v| i.get_entity_type(x)}, mandatory: true},
             'number'                    => {title: 'Number', modifier: proc{|i,x,v| TranstechHelper.sanitize_xlsx_str(x)}},
             'product_name'              => {title: 'Product Name', modifier: proc{|i,x,v| i.get_valid_product_name(x, v['entity_type'])}},
             'inventory_reference'       => {title: 'Inventory Reference'},
             'delivery_order_number'     => {title: 'Delivery Order Number'},
             'current_user_id'           => {modifier: proc{|i,x,v| i.file_upload_user_id}}
           }

  CONFIG = { model:                  TransportOrder, 
             type:                   :transaction, 
             dynamic_fields:         true,
             dbaction:               :update,
             custom_update_action:   :upload_additional_refs
           }


  def get_vendor_id(id_or_code, name)
    return creator_company&.id if id_or_code.blank? && name.blank? && creator_company.is_a?(ServiceProvider)
    creator_company.presence && creator_company.get_vendor_id_for(id_or_code, name, true)
  end

  def get_valid_product_name(_name, type)
    return _name if _name.present?
  end

  def get_customer_id(id_or_code, name)
    return creator_company&.id if id_or_code.blank? && name.blank?
    creator_company.presence && creator_company.get_primary_customer_id_for(id_or_code, name, true)
  end

  def get_entity_type(type)
    case type.to_s.classify.upcase
    when "LR", "TRANSPORTORDER" then "Lr"
    when "QUOTE", "REQUEST" then "Quote"
    when "CONSIGNMENTINVOICE", "PRODUCTINVOICE" then "ProductInvoice"
    when "CONSIGNMENTCONTENT", "LRCONTENT" then "LrContent"
    when "CONTRACT" then "Contract"
    when "VEHICLE" then "Vehicle"
    when "COMPANY" then "Company"
    end
  end

  def upload_additional_refs(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    current_user = User.find(attrs["current_user_id"])

    entity = get_entity(attrs)
    #raise ShipxException.new("Invalid Entity", self) if entity.blank?

    number = attrs['number']
    if !number.present?
      raise ShipxException.new("Invoice Number in Number field is mandatory for the draft lr", self) if attrs['entity_type'] == "Lr"
      raise ShipxException.new("Number is mandatory", self) if (attrs['entity_type'] == "Quote" || attrs['entity_type'] == "Contract" || attrs['entity_type'] == "Vehicle")
    end
    validate_data(current_user, entity, attrs)
    data = process_additional_ref_data(attrs, entity)
    raise ShipxException.new("At least one additional ref column should be specified", self) if data.blank?

    update_additional_refs(data, entity, current_user)
  end

  private

  def get_entity(attrs)
    case attrs[:entity_type]
    when "Lr" then get_lr(attrs[:number], attrs[:service_provider_id])
    when "Quote" then get_request(attrs[:number], attrs[:service_provider_id], attrs[:shipper_id])
    when "ProductInvoice" then get_consignment_invoice(attrs)
    when "LrContent" then get_consignment_content(attrs)
    when "Vehicle" then get_vehicle(attrs)
    when "Contract" then get_contract(attrs[:number], attrs[:service_provider_id], attrs[:shipper_id])
    when "Company" then get_company(attrs[:service_provider_id], attrs[:shipper_id])
    end
  end

  def get_company(service_provider_id, shipper_id)
    raise ShipxException.new("Inavlid Customer/Vendor", self) if [shipper_id, service_provider_id].compact.uniq.size < 2 || 
        ![shipper_id, service_provider_id].include?(creator_company_id)

    if shipper_id == creator_company_id && service_provider_id != creator_company_id
      company = Company.find_by_id(service_provider_id)
    else
      company = Company.find_by_id(shipper_id)
    end

    raise ShipxException.new("Company is Invalid.", self) unless company.present?
    company
  end

  def get_lr(number, sp_id)
    raise ShipxException.new("Service Provider is Mandatory.", self) unless sp_id.present?
    return nil unless number.present?
    lr = TransportOrder.where(number: number, service_provider_id: sp_id).uncanceled.all
    lr = TransportOrder.where(invoice_number: "Lr# " + number, service_provider_id: sp_id).uncanceled.all unless lr.size == 1
    lr = TransportOrder.includes(:transport_order_extension).where(service_provider_id: sp_id, transport_order_extensions: {draft: true}, invoice_number: number).uncanceled.all unless lr.present?
    lr.size == 1 ? lr.first.try(:master_lr) : nil
  end

  def get_request(number, sp_id, shipper_id)
    raise ShipxException.new("Shipper is Mandatory.", self) unless shipper_id.present?
    return nil unless number.present?
    r_id = number.gsub!(/[^0-9]/, '') if number.present?
    if sp_id.present? && shipper_id.present?
     request = Quote.where(id: r_id, requester_id: shipper_id).joins(:quote_service_provider_responses).where('responses.service_provider_id = ?', sp_id).where('requests.status <> ?', Request::CANCELED).all
    else
     request = Quote.where(id: r_id, requester_id: shipper_id).joins(:quote_service_provider_responses).where('requests.status <> ?', Request::CANCELED).all
    end
    request.first
  end

  def get_vehicle(attrs)
    number = attrs[:number]
    number = Vehicle.sanitize(number)
    vehicle = creator_company.managed_vehicles.find_by_registration_number(number) ||
              creator_company.owned_vehicles.find_by_registration_number(number) if number.present?
    vehicle
  end

  def get_contract(name, sp_id, shipper_id)
    raise ShipxException.new("Contract name is Mandatory.",self) unless name.present?

    if sp_id.blank? && shipper_id.blank?
      raise ShipxException.new("Contract customer or vendor should be specified",self)
    elsif sp_id.present? && shipper_id.present? && sp_id.to_i != creator_company&.id && shipper_id.to_i != creator_company&.id
      raise ShipxException.new("Invalid customer/vendor specified",self)
    end

    customer_id = shipper_id.present? ? shipper_id.to_i : creator_company&.id
    vendor_id = sp_id.present? ? sp_id.to_i : creator_company&.id

    contract = Contract.where(vendor_id: vendor_id).where(customer_id: customer_id).where(name: name).select(&:active?).all
    contract.size == 1 ? contract.first : nil
  end  

  def get_consignment_invoice(attrs)
    number     = attrs[:number]
    shipper_id = attrs[:shipper_id]
    delivery_order_number = attrs[:delivery_order_number]
    raise ShipxException.new("Unable to find shipper.", self) if (attrs[:shipper_name].present? || attrs[:shipper_code].present?) && shipper_id.blank?
    raise ShipxException.new("Shipper is Mandatory.", self) unless shipper_id.present?
    return nil unless number.present? || delivery_order_number.present?
     s_number = TranstechHelper.sanitize_xlsx_str(number)
     delivery_order_number = TranstechHelper.sanitize_xlsx_str(delivery_order_number)
     if delivery_order_number.nil?
      invoice = ConsignmentInvoice.joins(:lr).where(invoice_number: s_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
     elsif s_number.nil?
      invoice = ConsignmentInvoice.joins(:lr).where(delivery_order_number: delivery_order_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
     else 
      invoice = ConsignmentInvoice.joins(:lr).where(invoice_number: s_number, delivery_order_number: delivery_order_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
     end
     invoice.size == 1 ? invoice.first : nil
  end

  def get_consignment_content(attrs)
    number = attrs[:number]
    product_name = attrs[:product_name]
    inv_reference = attrs[:inventory_reference]
    delivery_order_number = attrs[:delivery_order_number]
    shipper_id = attrs[:shipper_id]
    raise ShipxException.new("Unable to find shipper.", self) if (attrs[:shipper_name].present? || attrs[:shipper_code].present?) && shipper_id.blank?
    raise ShipxException.new("Shipper is Mandatory.", self) unless shipper_id.present?
    return nil unless number.present? || delivery_order_number.present?
    s_number = TranstechHelper.sanitize_xlsx_str(number)
    delivery_order_number = TranstechHelper.sanitize_xlsx_str(delivery_order_number)
    if delivery_order_number.nil?
      ci = ConsignmentInvoice.joins(:lr).where(invoice_number: s_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
    elsif s_number.nil?
      ci = ConsignmentInvoice.joins(:lr).where(delivery_order_number: delivery_order_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
    else
      ci = ConsignmentInvoice.joins(:lr).where(invoice_number: s_number, delivery_order_number: delivery_order_number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all
    end
    lr_id = ci.size == 1 ? ci.first.try(:lr_id) : nil
    contents = lr_id.present? ? LrContent.joins(:lr).where(transport_orders: {shipper_id: shipper_id, id: lr_id}).where('transport_orders.state <> ?', Lr::CANCELED) :
                                LrContent.joins(:lr).where(transport_orders: {number: s_number, shipper_id: shipper_id}).where('transport_orders.state <> ?', Lr::CANCELED)
    if contents.present?
      contents = contents.where(delivery_order_number: delivery_order_number) if delivery_order_number.present?
      contents = contents.where(inventory_reference: inv_reference) if inv_reference.present?
      contents = contents.where(product_name: product_name) if product_name.present?
    end
    contents.size == 1 ? contents.first : nil
  end

  def validate_data(user, entity, attrs)
    _msg = attrs[:entity_type] == "Lr" && entity.blank? ? "Unable to find Lr." : nil
    _msg = attrs[:entity_type] == "Quote" && entity.blank? ? "Unable to find Request." : _msg
    _msg = attrs[:entity_type] == "ProductInvoice" && entity.blank? ? "Unable to find Consignment Invoice." : _msg
    _msg = attrs[:entity_type] == "LrContent" && entity.blank? ? "Unable to find Lr Content." : _msg
    _msg = attrs[:entity_type] == "Vehicle" && entity.blank? ? "Unable to find Vehicle Content." : _msg
    _msg = attrs[:entity_type] == "Contract" && entity.blank? ? "Unable to find Contract Content." : _msg
    raise ShipxException.new(_msg, self) if _msg.present?
    raise ShipxException.new("Access Denied", self) unless user.has_access?(entity)
    raise ShipxException.new("Permission required to update additional refs", self) if entity&.respond_to?(:can_user_manage_additional_ref?) && !entity.can_user_manage_additional_ref?(user)
    raise ShipxException.new("Additional Refs not found for this #{attrs[:entity_type]}", self) unless entity.respond_to?(:additional_ref)
  end

  def process_additional_ref_data(attrs, entity)
    new_hash = {}
    attrs.map do |k,v|
      next unless k.to_s.starts_with?("Ref.")
      key = k.to_s.gsub(/^Ref\./, "")
      config = entity.additional_ref_config if entity.present? && entity.respond_to?(:additional_ref_config)
      santized_key = config.present? && config.keys.detect { |ref_name| [key.to_s.downcase, key.to_s.downcase.gsub!(/[\s\t]/,'-'), key.to_s.downcase.gsub!(/[\s\t]/,'_')].include?(ref_name.to_s.titleize.downcase) }.presence || key&.sanitize_for_xml_json_key!
      new_hash[santized_key] = v if santized_key.present?
    end
    new_hash
  end

  def update_additional_refs(data, entity, current_user)
    additional_ref = entity.additional_ref
    additional_ref = entity.build_additional_ref_for_company unless additional_ref.present?
    additional_ref.current_user_id = current_user.try(:id)
    additional_ref.data = data
    additional_ref.save!
  end
end