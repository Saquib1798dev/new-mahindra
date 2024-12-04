class Integration::AdditionalRefsController < Integration::IntegrationsController
 before_action :authenticate_api_user
 before_action :only => [:manage] {|c| c.api_authorize_filter(:execute_additional_ref_manage_apis) }

 def manage
    current_company = @current_user.employed_by
    raise APIError.new(message: "Invalid input", status: APIError::RecordInvalid, code: "API00042") if params[:additional_ref].blank?

    params[:additional_ref][:entity_type] = get_entity_type(params[:additional_ref][:entity_type])
    params[:additional_ref][:shipper_id] =  get_customer_id(params[:additional_ref][:shipper_code], params[:additional_ref][:shipper_name])
    params[:additional_ref][:service_provider_code] = get_vendor_id(params[:additional_ref][:service_provider_code],params[:additional_ref][:service_provider])

    entity = get_entity(params[:additional_ref])

    validate_data(@current_user, entity, params[:additional_ref])

    data = process_additional_ref_data(params[:additional_ref])
    raise ShipxException.new("At least one additional ref column should be specified", self) if data.blank?

    update_additional_refs(data, entity, @current_user)
  end
  
  def get_customer_id(id_or_code, name)
    return current_company&.id if id_or_code.blank? && name.blank?
    current_company.presence && current_company.get_primary_customer_id_for(id_or_code, name, true)
  end

  def get_vendor_id(id_or_code, name)
    return current_company&.id if id_or_code.blank? && name.blank? && current_company.is_a?(ServiceProvider)
    current_company.presence && current_company.get_vendor_id_for(id_or_code, name, true)
  end

  def get_entity_type(type)
    case type.to_s.classify.upcase
    when "LR", "TRANSPORTORDER" then "Lr"
    when "QUOTE", "REQUEST" then "Quote"
    when "CONSIGNMENTINVOICE", "PRODUCTINVOICE" then "ProductInvoice"
    when "INVOICE" then "Invoice"
    when "LRCONTENT", "CONSIGNMENTCONTENT" then "LrContent"
    when "CONTRACT" then "Contract"
    when "VEHICLE" then  "Vehicle"
    end
  end

  def get_entity(attrs)
    case attrs[:entity_type]
    when "Lr" then get_lr(attrs[:id], attrs[:number])
    when "Quote" then get_request(attrs[:id], attrs[:number])
    when "ProductInvoice" then get_consignment_invoice(attrs[:id], attrs[:number], attrs[:shipper_id])
    when "Invoice" then get_invoice(attrs[:id], attrs[:number])
    when "LrContent" then get_consignment_content(attrs)
    when "Vehicle" then get_vehicle(attrs)
    when "Contract" then get_contract(attrs[:number], attrs[:service_provider_code], attrs[:shipper_id])
    end
  end

  def get_lr(id, number)
    return nil unless number.present? || id.present?
    lr = TransportOrder.where(id: id).uncanceled.all if id.present?
    lr = TransportOrder.where(number: number).uncanceled.all unless id.present?
    lr = TransportOrder.where(invoice_number: "Lr# " + number).uncanceled.all unless lr.size == 1
    lr.size == 1 ? lr.first.try(:master_lr) : nil
  end

  def get_request(id, number)
    return nil unless id.present? || number.present?
    r_id = id if id.present?
    r_id = number.gsub!(/[^0-9]/, '') unless id.present?
    request = Quote.where(id: r_id).where('requests.status <> ?', Request::CANCELED).all
    request.first
  end

  def get_vehicle(attrs)
    number = attrs[:number]
    number = Vehicle.sanitize(number)
    vehicle = current_company.managed_vehicles.find_by_registration_number(number) ||
              current_company.owned_vehicles.find_by_registration_number(number) if number.present?
    if vehicle.blank?
      raise ShipxException.new("Unable to find vehicle",self)
    else
      vehicle
    end
  end

  def get_contract(name, sp_id, shipper_id)
    raise ShipxException.new("Contract name is Mandatory.",self) unless name.present?

    if sp_id.blank? && shipper_id.blank?
      raise ShipxException.new("Contract customer or vendor should be specified",self)
    elsif sp_id.present? && shipper_id.present? && sp_id.to_i != current_company&.id && shipper_id.to_i != current_company&.id
      raise ShipxException.new("Invalid customer/vendor specified",self)
    end

    customer_id = shipper_id.present? ? shipper_id.to_i : current_company&.id
    vendor_id = sp_id.present? ? sp_id.to_i : current_company&.id

    contract = Contract.where(vendor_id: vendor_id).where(customer_id: customer_id).where(name: name).select(&:active?).all
    contract.size == 1 ? contract.first : nil
  end  

  def get_consignment_invoice(id, number, shipper_id)
    return nil unless id.present? || number.present?
    raise ShipxException.new("Shipper is Mandatory.", self) if id.blank? && shipper_id.blank?
    invoice = ConsignmentInvoice.joins(:lr).where(id: id).where('transport_orders.state <> ?', Lr::CANCELED).all if id.present?
    invoice = ConsignmentInvoice.joins(:lr).where(invoice_number: number).where('transport_orders.shipper_id =?', shipper_id).where('transport_orders.state <> ?', Lr::CANCELED).all unless id.present?
    invoice.size == 1 ? invoice.first : nil
  end

  def get_consignment_content(attrs)
    number     = attrs[:number]
    product_name = attrs[:product_name]
    inv_reference = attrs[:inventory_reference]
    delivery_order_number = attrs[:delivery_order_number]
    shipper_id = attrs[:shipper_id]
    raise ShipxException.new("Unable to find shipper.", self) if (attrs[:shipper_name].present? || attrs[:shipper_code].present?) && shipper_id.blank?
    raise ShipxException.new("Shipper is Mandatory.", self) unless shipper_id.present?
    return nil unless number.present?
     s_number = TranstechHelper.sanitize_xlsx_str(number)
     contents = LrContent.joins(:lr).where(transport_orders: {number: s_number, shipper_id: shipper_id}).where('transport_orders.state <> ?', Lr::CANCELED)
     contents = contents.where(delivery_order_number: delivery_order_number) if delivery_order_number.present?
     contents = contents.where(inventory_reference: inv_reference) if inv_reference.present?
     contents = contents.where(product_name: product_name) if product_name.present?
     contents.size == 1 ? contents.first : nil
  end

  def get_invoice(id, number)
    return nil unless id.present? || number.present?
    invoice = Invoice.where(id: id).where('status <>?', Invoice::CANCELED).all if id.present?
    invoice = Invoice.where(number: number ).where('status <>?', Invoice::CANCELED).all unless id.present?
    invoice.size == 1 ? invoice.first : nil
  end

  def validate_data(user, entity, attrs)
    _msg = attrs[:entity_type] == "Lr" && entity.blank? ? "Unable to find Lr." : nil
    _msg = attrs[:entity_type] == "Quote" && entity.blank? ? "Unable to find Request." : _msg
    _msg = attrs[:entity_type] == "ProductInvoice" && entity.blank? ? "Unable to find Consignment Invoice." : _msg
    _msg = attrs[:entity_type] == "Invoice" && entity.blank? ? "Unable to find Invoice." : _msg
    _msg = attrs[:entity_type] == "LrContent" && entity.blank? ? "Unable to find Lr Content." : _msg
    _msg = attrs[:entity_type] == "Contract" && entity.blank? ? "Unable to find Contract." : _msg
    _msg = attrs[:entity_type] == "Vehicle" && entity.blank? ? "Unable to find Vehicle." : _msg
    raise ShipxException.new(_msg, self) if _msg.present?
    raise ShipxException.new("Invalid Entity Type", self) if entity.blank?
    raise ShipxException.new("Access Denied", self) unless user.has_access?(entity)
    #raise ShipxException.new("Permission required to update additional refs", self) if entity&.respond_to?(:can_user_manage_additional_ref?) && !entity.can_user_manage_additional_ref?(user)
    raise ShipxException.new("Additional Refs not found for this #{attrs[:entity_type]}", self) unless entity.respond_to?(:additional_ref)
  end

  def process_additional_ref_data(attrs)
    new_hash = {}
    attrs.map do |k,v|
      next unless k.to_s.starts_with?("ref_")
      key = k.to_s.gsub(/^ref\_/, "")
      santized_key = key&.sanitize!
      new_hash[santized_key] = v if santized_key.present?
    end
    new_hash
  end

  def update_additional_refs(data, entity, current_user)
    additional_ref = entity.additional_ref
    additional_ref = entity.build_additional_ref_for_company unless additional_ref.present?
    additional_ref.current_user_id = current_user.try(:id)
    additional_ref.data = data
    if additional_ref.save!
      respond_to do |format|
        _proc = Proc.new do |op, rec|
          op[:builder].tag!('id', additional_ref&.additional_referenceable&.id)
          if additional_ref&.additional_referenceable&.class.name == "ConsignmentInvoice"
            op[:builder].tag!('number', additional_ref.additional_referenceable&.invoice_number)
          elsif additional_ref&.additional_referenceable&.class.name == "LrContent"
            op[:builder].tag!('number', additional_ref.additional_referenceable.try(:lr).try(:number))
            op[:builder].tag!('product-name', additional_ref.additional_referenceable&.product_name)
            op[:builder].tag!('inventory-reference-number', additional_ref.additional_referenceable&.inventory_reference_number)
            op[:builder].tag!('delivery-order-number', additional_ref.additional_referenceable&.delivery_order_number)
          elsif additional_ref&.additional_referenceable&.class.name == "Contract"
            op[:builder].tag!('name', additional_ref&.additional_referenceable&.name)
          else
            op[:builder].tag!('number', additional_ref&.additional_referenceable&.number)
          end
          op[:builder].tag!('entity-type', additional_ref&.additional_referenceable&.class.name)

        if additional_ref&.additional_referenceable&.class.name == "Contract"
          op[:builder].tag!('customer-code', additional_ref&.additional_referenceable&.customer&.code)
          op[:builder].tag!('customer-name', additional_ref&.additional_referenceable&.customer&.name)
        elsif additional_ref&.additional_referenceable&.class.name != "Vehicle"
          op[:builder].tag!('shipper-code', additional_ref&.additional_referenceable&.shipper&.code)
          op[:builder].tag!('shipper-name', additional_ref&.additional_referenceable&.shipper&.name)
        end 

          additional_ref.data.map do |k, v|
            op[:builder].tag!('ref-'+ k.dasherize, v)
          end
        end
        _xml = additional_ref.to_xml(only: {}, procs: [_proc], root: :additional_ref)
        format.xml { render xml: _xml}
        format.json {render json: Hash.from_xml(_xml).to_json}
      end
    else 
      raise APIError.new(message: "Unable to add additional ref. #{additional_ref.errors&.full_messages.to_s}", status: APIError::RecordInvalid)
    end
  end

end
