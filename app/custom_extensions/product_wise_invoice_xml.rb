class ProductWiseInvoiceXml 
 def invoice_custom_print_xml(params)
  role = params[:role]
  @invoice = params[:invoice]
  return nil if @invoice.blank?
  if role == "vendor"
    print_xml = vendor_print_xml
  else
    print_xml = customer_print_xml
  end
  return print_xml
 end

 def vendor_print_xml
  invoice_print_xml(true, false)
 end

 def customer_print_xml
  invoice_print_xml(false, true)
 end

 def invoice_print_xml(is_vendor=false, is_customer=false)
  _products = Proc.new do |op, rec|
    rec.transport_orders.map(&:lr_contents).flatten.map(&:product_name).uniq.each do |l|
      op[:builder].tag!('name', l)
    end
      
  end

  _proc = Proc.new do |op, rec|
      invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_products], root: 'products')
    end

    _triporder_lrs = Proc.new do |op, rec|
      transport_order_level_xml(op[:builder], rec, true)
      @invoice.to_xml(skip_instruct: true, only: {})
    end

    _avorder_lrs = Proc.new do |op, rec|
      transport_order_level_xml(op[:builder], rec, true)
      @invoice.to_xml(skip_instruct: true, only: {})
    end
    _to_charge_notes = Proc.new do |op, rec|
      rec.charge_notes.each do |k,v|
        op[:builder].tag!(k.gsub(/[ ,_]/, '-'), v) if v.present?
      end
      @invoice.to_xml(skip_instruct: true, only: {})
    end

    _to_charges = Proc.new do |op, rec|
      rec.charges.each do |k, v|
        op[:builder].tag!(k.gsub(/[ ,_]/, '-'), v)
      end
      rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charge_notes], root: 'notes') if !rec.is_a?(AttachedVehicleOrder)
    end

    _xml_product_detail = Proc.new do |op, content|
      op[:builder].tag!("product-id", content.product_id)
      op[:builder].tag!("product-name", content.product_name)
      op[:builder].tag!("units", content.units.to_f)
      op[:builder].tag!("unit-type", content.unit_type)
      op[:builder].tag!("category-id", content.product_category_id)
      freight_charge = content.lr.freight_charge_lines.select{ |l| l.try(:rating_rule).try(:product_category_id).present? && l.try(:rating_rule).try(:product_category_id) == content.try(:product_category_id) }
      op[:builder].tag!("rate", freight_charge.size == 1 ? freight_charge.last.try(:unit_charge).to_f * content.units.to_f : '') 
      @invoice.to_xml(skip_instruct: true, only: {})
  end


    _xml_product_details = Proc.new do |op, rec|
      rec.lr_contents.select(&:product_category_id).each do |content|
        content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_detail], root: 'product_detail')  
    end
    @invoice.to_xml(skip_instruct: true, only: {})
    end

    @xml_loop_increment = 1

    _document_props = Hash.new.tap do |props|
      props[:only] = {}
      props[:methods] = transport_order_level_method_xml
      props[:procs] = Proc.new do |op, rec|
        transport_order_level_xml(op[:builder], rec)
        rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_to_charges, ], root: 'charges') if rec.get_charge_line_items.present?
        rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_details ], root: 'product_details') 
        if rec.type == "TripOrder" && rec.lrs.present?
          rec.lrs.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: transport_order_level_method_xml(true), procs:[_triporder_lrs])
        elsif rec.type == "AttachedVehicleOrder" && rec.filtered_transport_orders.present?
          rec.filtered_transport_orders.to_xml(builder: op[:builder], skip_instruct: true, only: {}, methods: transport_order_level_method_xml(true), procs:[_avorder_lrs])
        end
      end
    end
    # transport_orders = @invoice.transport_orders
    # _childern = {  transport_orders: _document_props }
    @invoice.to_xml(skip_instruct: true, only: {}, methods: invoice_header_level_method_xml, procs: [_proc], include: {transport_orders: _document_props }, root: 'invoice')
  end

 def invoice_header_level_xml(xml, rec, is_vendor=false, is_customer=false)
    xml.tag!('show-advance-paid', rec.show_advance_paid?)
    xml.tag!('invoice-date', TranstechHelper.notify_date_without_time(rec.invoice_date))
    xml.tag!('number', rec.display_invoice_number)
    override_address_line = [rec.invoice_addressline_1, rec.invoice_addressline_2, rec.invoice_addressline_3, rec.invoice_pincode, rec.invoice_city, rec.invoice_state].select(&:present?).present?

    xml.tag!('vendor-address-code', rec.vendor_address.try(:code))

    xml.tag!('vendor-address-line1', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_1, rec.vendor_address.try(:address_line1)))
    xml.tag!('vendor-address-line2', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_2, rec.vendor_address.try(:address_line2)))
    xml.tag!('vendor-address-line3', get_print_address(is_vendor && override_address_line, rec.invoice_addressline_3, rec.vendor_address.try(:address_line3)))
    xml.tag!('vendor-city-name', get_print_address(is_vendor && override_address_line, [rec.invoice_city, rec.invoice_state], rec.vendor_address.try(:city_name)))
    xml.tag!('vendor-pin', get_print_address(is_vendor && override_address_line, rec.invoice_pincode, rec.vendor_address.try(:pin)))

    xml.tag!('vendor-state', get_print_address(is_vendor && override_address_line, rec.invoice_state, rec.vendor_address.try(:state)))
    xml.tag!('vendor-state-code', get_print_address(is_vendor && override_address_line, State.code_for(rec.invoice_state), rec.vendor_address.try(:state_code)))

    xml.tag!('customer-address-code', rec.customer_address.try(:code))
    xml.tag!('customer-address-line1', get_print_address(is_customer && override_address_line, rec.invoice_addressline_1, rec.customer_address.try(:address_line1)))
    xml.tag!('customer-address-line2', get_print_address(is_customer && override_address_line, rec.invoice_addressline_2, rec.customer_address.try(:address_line2)))
    xml.tag!('customer-address-line3', get_print_address(is_customer && override_address_line, rec.invoice_addressline_3, rec.customer_address.try(:address_line3)))
    xml.tag!('customer-city-name', get_print_address(is_customer && override_address_line, [rec.invoice_city, rec.invoice_state], rec.customer_address.try(:city_name)))
    xml.tag!('customer-pin', get_print_address(is_customer && override_address_line, rec.invoice_pincode, rec.customer_address.try(:pin)))
    xml.tag!('customer-state', get_print_address(is_customer && override_address_line, rec.invoice_state, rec.customer_address.try(:state)))
    xml.tag!('customer-state-code', get_print_address(is_customer && override_address_line, State.code_for(rec.invoice_state), rec.customer_address.try(:state_code)))
    xml.tag!('additional-notes-1', rec.additional_notes_1)
    xml.tag!('additional-notes-2', rec.additional_notes_2)
    xml.tag!('additional-notes-3', rec.additional_notes_3)
    xml.tag!('closing-notes', rec.closing_notes)
    xml.tag!('customer-ref-number', rec&.customer_ref_number)

    xml.tag!('cst-number', rec.vendor.try(:cst_number))
    xml.tag!('st-number', rec.vendor.try(:st_number))
    xml.tag!('tin', rec.vendor_facility.try(:tin) || rec.vendor_address.try(:tin))
    xml.tag!('logo',rec.vendor.try(:logo))
    xml.tag!('logo-small',rec.vendor.try(:logo, :small))
    xml.tag!('vendor-gst-number',rec.vendor_address.try(:gst_no))
    xml.tag!('vendor-pan-no', rec.vendor.try(:pan_number))
    xml.tag!('vendor-address-text',rec.vendor_address.try(:address))

    xml.tag!('customer-cst-number', rec.customer.try(:cst_number))
    xml.tag!('customer-st-number', rec.customer.try(:st_number))
    xml.tag!('customer-tin', rec.customer_facility.try(:tin) || rec.customer_address.try(:tin))
    xml.tag!('customer-gst-number', rec.customer_gst_number)
    xml.tag!('customer-pan-number', rec.customer.try(:pan_number))
    xml.tag!('service-provider-address-text',ServiceProvider.find(@invoice.vendor_id).try(:address_text))
    xml.tag!('transport-orders-count',rec.transport_orders.count)
    xml.tag!("proforma-invoice", rec.prepared? ? 'PROFORMA ': '')

    if rec.contract.present?
      xml.tag!('contract-name', @invoice.contract.try(:name))
      xml.tag!('credit-days',@invoice.contract.try(:credit_days))
      xml.tag!('contract-service-code', @invoice.contract_service_code)
      xml.tag!('contract-service-description', @invoice.contract_service.try(:description))
      xml.tag!('cgst-percentage', Gst.tax_based_on(RatingRule::CGST_TAX, rec)  ? Gst.cgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
      xml.tag!('sgst-percentage', Gst.tax_based_on(RatingRule::SGST_TAX, rec)  ? Gst.sgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
      xml.tag!('igst-percentage', Gst.tax_based_on(RatingRule::IGST_TAX, rec)  ? Gst.igst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
      xml.tag!('utgst-percentage',Gst.tax_based_on(RatingRule::UTGST_TAX, rec) ? Gst.utgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
      xml.tag!('gst-payable-under-reverse-charge', Gst.gst_reverse_charge?(@invoice.contract.try(:provided_service), @invoice.invoice_date))
    end
  end

  def transport_order_level_xml(xml, rec, inner_level=nil)

    xml.tag!("type", rec.type)
    xml.tag!("is-ftl", rec.is_full_load?)
    xml.tag!("id", rec.id)
    xml.tag!("product-invoice-number", rec.invoice_number)
    xml.tag!("postion", @xml_loop_increment += 1)
    xml.tag!("created-at", TranstechHelper.notify_date_without_time(rec.created_at))
    xml.tag!("delivered-at", TranstechHelper.notify_date_without_time(rec.delivered_at))
    xml.tag!("service-option", rec.try(:provided_service_option).try(:name))
    xml.tag!("comments", rec.delivered_at.present? && rec.eta.present? ? (rec.delivered_at > rec.eta ? "Delayed" : "Ontime") : "-")
    xml.tag!("ref-1", rec.ref1)
    xml.tag!("lr-moment-type", rec&.consignor_address&.facility_category&.name) #new_pfizer
    xml.tag!("lr-location-type", rec&.notes) #new_pfizer
    xml.tag!("lr-trip-number", rec&.manifests&.first&.number) #new for iutn #new_pfizer

    if inner_level.blank?
      xml.tag!("other-charge", TranstechHelper.notify_price(rec.other_charge))
      xml.tag!("service-tax", TranstechHelper.notify_price(rec.service_tax))
      xml.tag!("tax-rate", rec.tax_rate('freight_charge'))
      xml.tag!("total-advance-paid", TranstechHelper.notify_price(rec.total_advance_paid))
      xml.tag!("total-balance-payable", TranstechHelper.notify_price(rec.total_balance_payable))
      xml.tag!("total-charge", TranstechHelper.notify_price(rec.total_charge))
    end

    if rec.try(:rating_rule).present?
      rating_rule = rec.rating_rule
      xml.tag!('rating-rule-freight-charge',rating_rule.forward_transportation_charges_per_unit)
      xml.tag!('rating-rule-min-charge',rating_rule.min_charges)
      xml.tag!('rating-rule-fixed-charge',rating_rule.fixed_charges)
      xml.tag!('rating-rule-minimum-units',rating_rule.minimum_units.to_f)
      xml.tag!('rating-rule-minimum-units-measure',rating_rule.unit) if rating_rule.minimum_units.to_f > 0
      xml.tag!('rating-rule-unit',rating_rule.unit)
      xml.tag!('rating-rule-lower-unit-limit',rating_rule.lower_unit_limit)
      xml.tag!('rating-rule-higher-unit-limit',rating_rule.higher_unit_limit)
      xml.tag!('charge-line-unit-rate',rec.charge_line_unit_rate)
      xml.tag!('charge-line-unit-measure',rec.charge_line_unit_measure)
    end

    if rec.type == "TripOrder" && rec.manifest.present?
      manifest = rec.manifest
      lane = manifest.lane
      challan = manifest.challan
      xml.tag!("vehicle-number", manifest.vehicle_number)
      xml.tag!("truck-type", manifest.truck_category.try(:name))
      xml.tag!("truck-weight", manifest.truck_category.try(:max_weight))
      xml.tag!("reference-number", manifest.try(:reference_number))
      xml.tag!("trip-number", manifest.number)
      xml.tag!("origin-name", lane.origin_name)
      xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(manifest.dispatch_time))
      xml.tag!("number-of-packages", manifest.number_of_packages)
    else
      if rec.type == "AttachedVehicleOrder"
        xml.tag!("vehicle-number", rec.attached_vehicle.try(:vehicle).try(:registration_number))
        xml.tag!("truck-type", rec.attached_vehicle.try(:truck_category_name))
        xml.tag!("truck-weight", rec.attached_vehicle.try(:vehicle).try(:truck_category).try(:max_weight))
        xml.tag!("leased-service-provider-name", rec.attached_vehicle.try(:leased_service_provider).try(:name))
        xml.tag!("free-kms", rec.free_and_used_kms[0].to_f.round(2))
        xml.tag!("used-kms", rec.free_and_used_kms[1].to_f.round(2))
      elsif rec.is_full_load?
        xml.tag!("vehicle-number", rec.vehicle.try(:registration_number))
        xml.tag!("truck-type", rec.truck_category.try(:name))
        xml.tag!("truck-weight", rec.truck_category.try(:max_weight))
        xml.tag!("trip-number", rec.requestable.number) if rec.is_a?(Challan) && rec.requestable.is_a?(Manifest)
        xml.tag!("number-of-packages", rec.try(:number_of_packages))
      elsif rec.type != "SuppServiceOrderBill"
        pro_challan_last = rec.procurement_challans.last
        xml.tag!("vehicle-number", pro_challan_last.try(:vehicle).try(:registration_number))
        xml.tag!("truck-type", pro_challan_last.try(:truck_category).try(:name))
        xml.tag!("truck-weight", pro_challan_last.try(:truck_category).try(:max_weight))
        xml.tag!("number-of-packages", rec.try(:number_of_packages))
      end
      xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(rec.dispatch_date))
      xml.tag!("dispatch-date-time", TranstechHelper.notify_date(rec.dispatch_date))
    end
  end

  def transport_order_level_method_xml(inner_level=nil)
    to_methods = [:number, :transport_order_reference, :weight_in_tonnes, :volumetric_weight_in_kgs, :consignor_city, :consignor_pin,
                  :consignor_state, :consignee_city, :consignee_pin, :consignee_state, :consignor_company_name, :consignee_company_name, :weight_in_kgs, 
                  :volumetric_weight_in_tonnes, :ref1, :ref2, :product_name, :driver_name, :driver_mobile_number, :consignor_facility_code,
                  :consignee_facility_code,:eway_bill, :consignment_value, :chargable_weight_in_kgs, :chargable_weight_in_tonnes]
    inner_level.present? ? to_methods : to_methods += [:freight_charge]
  end

  def invoice_header_level_method_xml
    [ :id, :vendor_code, :vendor_name, :customer_code, :customer_name, :shipper_code, :shipper_name, :customer_facility_name, :vendor_facility_name, :charges, :total_charge, :total_charge_in_words, :other_charge, :total_advance_paid,
      :total_balance_payable]
  end

  def get_print_address(override_address, address_from_invoice, address_from_contract)
    return address_from_contract unless override_address
    current_address = address_from_invoice.is_a?(Array) ? address_from_invoice.map(&:presence).compact.join(", ") : address_from_invoice
  end

end

