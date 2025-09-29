class MnmProductWiseInvoiceXml
    def invoice_custom_print_xml(params)
      role = params[:role]
      @invoice = params[:invoice]
      @print = params[:action_name]
      Rails.logger.info "-----------invoice_custom_print_xml---------#{params.inspect}-----#{params[:action_name]}-----processing-----"
      return nil if @invoice.blank? || @invoice.is_a?(ActiveRecord::Relation)
      if role == "vendor"
        print_xml = vendor_print_xml
      else
        print_xml = customer_print_xml
      end
      Rails.logger.info "in1000: #{print_xml}"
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
        rec.transport_orders.each do |to|
          if to.is_a?(Lr)
            Array(to.lr_contents).flatten.map(&:product_name).uniq.each do |l|
              op[:builder].tag!('name',l)
            end
          else
            Array(to.contents).flatten.map(&:product_name).uniq.each do |l|
              op[:builder].tag!('name',l)
            end
          end
        end
      end

_proc = Proc.new do |op, rec|
        invoice_header_level_xml(op[:builder], rec, is_vendor, is_customer)
        rec.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_products], root: 'products')
      end
 _triporder_lrs = Proc.new do |op, rec|
        Rails.logger.info "ic1000: #{rec}"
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
        lr = content.try(:lr_id).present? ? Lr.where(id: content&.lr_id).first : nil
        op[:builder].tag!("consignee-company-name", content&.product_id)
        op[:builder].tag!("product-id", content.product_id)
        op[:builder].tag!("product-name", content.product_name)
        op[:builder].tag!("units", content.units.to_f)
        op[:builder].tag!("lr-units", content&.units.to_f)
        op[:builder].tag!("lr-vehicle-number", lr&.manifests&.first&.vehicle_number)
        op[:builder].tag!("lr-product-name", content&.product_name)
        op[:builder].tag!("lr-product-invoice-number", lr&.invoice_number)
        op[:builder].tag!("unit-type", content.unit_type)
        op[:builder].tag!("category-id", content.product_category_id)
        op[:builder].tag!("product-category-name", content.product_category_name)
        op[:builder].tag!("product-description", content.product_description)
        op[:builder].tag!("inventory-reference", content.inventory_reference)
        op[:builder].tag!("delivery-order-number", content.delivery_order_number)
        op[:builder].tag!("lr-trip-number", lr&.manifests&.first&.number) #new for iutn #new_pfizer
        lr = content.try(:lr_id).present? ? Lr.where(id: content.lr_id).first : nil
        @main_challan_charge_line_items = lr&.manifests&.first&.challan&.get_charge_line_items&.select { |c| c.description == "freight_charge" } 
        if @filtered_charges.present?
          matching_charge = @filtered_charges.find do |cl|
            cl&.rating_rule&.product_category_id.eql?(content&.product&.product_category_id)
          end
          if matching_charge.present?
            op[:builder].tag!("forward_transportation_charges_per_unit", matching_charge&.rating_rule&.forward_transportation_charges_per_unit.to_f * content.units.to_f)
          end
        elsif @main_challan_charge_line_items.present?
          matching_charge = @main_challan_charge_line_items.find do |cl|
            cl&.rating_rule&.product_category_id.eql?(content&.product&.product_category_id)
          end
          if matching_charge.present?
            op[:builder].tag!("main_forward_transportation_charges_per_unit", matching_charge&.rating_rule&.forward_transportation_charges_per_unit.to_f * content.units.to_f)
          end
        end
        op[:builder].tag!("lr-charge",  lr&.manifests&.first&.challan&.get_charge_line_items&.select { |c| c.description == "freight_charge" }&.first&.total_charge.to_f)
        if lr.present?
          op[:builder].tag!("lr-number", lr&.try(:number))
          op[:builder].tag!("lr-product-invoice-number", lr&.invoice_number)
          op[:builder].tag!("lr-units", content&.units.to_f)
          op[:builder].tag!("lr-truck-type", lr&.manifests&.first&.truck_category&.name )
          op[:builder].tag!("lr-truck-max-weight", lr&.manifests&.first&.truck_category&.max_weight.to_f)
	  op[:builder].tag!("new-date-of-delivery", TranstechHelper.notify_date_without_time(Lr.where(id: lr.try(:id)).last.delivered_at))
          op[:builder].tag!("lr-vehicle-number", lr&.manifests&.first&.vehicle_number)
          query = <<~SQL
            CASE category_codes.name
              WHEN 'SD_Dealer' THEN 'Dealer'
              WHEN 'RSY_SD' THEN 'Depot'
              ELSE category_codes.name
            END AS type_of_customers
          SQL
          result = CategoryCode.select(query).where(id: Facility.select(:facility_category_id).where(id: lr&.consignee_address_id))
          op[:builder].tag!("lr-type-of-customer", result.map(&:type_of_customers).first)
          # destination_km = ChargeLineItem.where(chargeable_id: lr&.manifests&.first&.trip_order_id, chargeable_type: 'TransportOrder').sum(:units)
          # rate_per_km = ChargeLineItem.where(description: 'freight_charge',chargeable_id: lr&.manifests&.first&.trip_order_id,chargeable_type: 'TransportOrder').limit(1).pluck(:unit_charge).first
          chargeable_id = lr&.manifests&.first&.trip_order_id || lr.id
          destination_km = ChargeLineItem.where(chargeable_id: chargeable_id, chargeable_type: 'TransportOrder').sum(:units)
          rate_per_km = ChargeLineItem.where(description: 'freight_charge',chargeable_id: chargeable_id,chargeable_type: 'TransportOrder').limit(1).pluck(:unit_charge).first
          op[:builder].tag!("destination-km", destination_km)
          op[:builder].tag!("rate-per-km", rate_per_km)
          op[:builder].tag!("lr-invoice-number", content.delivery_order_number)
          op[:builder].tag!("new-date-of-delivery", TranstechHelper.notify_date_without_time(Lr.where(id: lr.try(:id)).last&.delivered_at))
	  op[:builder].tag!("lr-consignor-city", lr.try(:consignor_city)) #new_lp
          op[:builder].tag!("lr-consignee-city", lr.try(:consignee_city)) #new_lp
          op[:builder].tag!("lr-consignee-state", lr.try(:consignee_state))
          op[:builder].tag!("lr-dispatch-date", TranstechHelper.notify_date_without_time(lr&.dispatch_date))
          op[:builder].tag!("product-count", lr&.manifests&.first&.contents&.count)
          op[:builder].tag!("lr-consignor-facility-code", lr.consignor_facility_code) #new_lp
          op[:builder].tag!("lr-consignor-facility-name", lr.consignor_facility_name) #new_lp
          op[:builder].tag!("lr-moment-type", lr&.consignor_address&.facility_category&.name) #new_pfizer
          op[:builder].tag!("lr-location-type", lr&.notes) #new_pfizer
          op[:builder].tag!("lr-delivery-date", TranstechHelper.notify_date_without_time(lr.try(:delivered_at))) #new_lp
          op[:builder].tag!("lr-product-invoice-number", lr.invoice_number) #new_lp
          op[:builder].tag!("lr-inventory-reference", content&.inventory_reference) #new_lp
          op[:builder].tag!("lr-trip-number", lr&.manifests&.first&.number) #new for iutn #new_pfizer
          op[:builder].tag!("lr-consignor-company-name", lr.try(:consignor_company_name))
	  op[:builder].tag!("consignee-company-name", lr.try(:consignee_company_name))
          op[:builder].tag!("total-charges", lr.try(:total_charges))
        end
 op[:builder].tag!("weight-per-unit", content.try(:unit_weight)/content.try(:units)) if content.try(:unit_weight).present?
        event = lr.present? ? lr.events.where(event_type: "REACHED_DESTINATION") : nil
        if event.present?
          #e = event.first.try(:created_at)
          e = event.first #new_lp
	  op[:builder].tag!("reached-destination", TranstechHelper.notify_date_without_time(e.try(:created_at)))
	  op[:builder].tag!("reached-destination-occurred-at", TranstechHelper.notify_date_without_time(e.try(:occurred_at))) #new_lp
        end
        freight_charges_per_unit = (lr.manifests.present? && lr.manifests.first.trip_order.present?) ? lr.manifests.first.trip_order.try(:charge_line_items).map(&:unit_charge) : nil
	 freight_units_charge_line_items =  freight_charges_per_unit.present? ? lr.manifests.first.trip_order.try(:charge_line_items).select { |item| item.unit_measure.downcase == "units" }.map(&:unit_charge) : nil
        #freight_charge_for_units = freight_units_charge_line_items.present?  ? freight_units_charge_line_items.select{|charge| charge!=0}.sort : nil
        #freight_charges_per_unit = freight_charges_per_unit.present? ? freight_charges_per_unit.select{|charge| charge!=0}.sort : nil
        freight_charges_per_unit = (lr.manifests.present? && lr.manifests.first.trip_order.present?) ? lr.manifests.first.trip_order.try(:charge_line_items).map{|cl| cl.unit_charge if cl.unit_measure=='Units'} : nil
	freight_charges_per_unit = freight_charges_per_unit.present? ? freight_charges_per_unit.select{|charge| charge!=0 && charge!=nil}.sort : nil

	total = (lr.manifests.present? && lr.manifests.first.trip_order.present?) ? lr.manifests.first.trip_order.try(:total_charge_minus_tax) : 0

	# ba_template_name = "MNM_fesob_invoice_print_ba.xsl"
  ba_template_name = "MNM_fesob_invoice_print_new.xsl"
	# if ((@invoice.print_group.present? && @invoice.print_group.include?(ba_template_name)) || @invoice.customer.vendor?(@invoice.vendor))
  if ((@invoice.print_group.present? && @invoice.print_group.include?(ba_template_name)) || is_vendor == true)
            #total = (lr.manifests.present? && lr.manifests.first.challan.present? && lr.manifests.first.challan.base_charge!=0 ) ? lr.manifests.first.challan.base_charge : lr.manifests.first.challan.freight_charge
	    total = (lr.manifests.present? && lr.manifests.first.try(:challan).present? && lr.manifests.first.try(:challan).try(:base_charge)!=0 ) ? lr.manifests.first.try(:challan).try(:base_charge) : lr.manifests.first.try(:challan).try(:freight_charge)
       	end
	reg, arj, oth = @reg, @arj, @oth
	tot_num = reg + arj + oth
	fc_per_unit = (tot_num.present? && total.present? && tot_num > 0 && total > 0) ? total/tot_num : 0
        u_m = (lr.manifests.present? && lr.manifests.first.trip_order.present?) ? lr.manifests.first.trip_order.try(:charge_line_items).map(&:unit_measure) : nil
        #u_m = u_m.include?(Units)
        if u_m.present? && u_m.include?("Units") #lr.present? && !lr.try(:rating_rule).present? && freight_charges_per_unit.present?
          if content.product_description.downcase == "regular"
            op[:builder].tag!("fc-per-unit",  freight_charges_per_unit[0])
	  elsif (content.product_description.downcase == "arjun" || content.product_description.downcase == "p2" || content.product_description.downcase == "big") && freight_charges_per_unit.size > 1
            op[:builder].tag!("fc-per-unit",  freight_charges_per_unit[1] )
          end
        elsif (content.product_description.downcase == "regular" || content.product_description.downcase == "arjun" || content.product_description.downcase == "p2" || content.product_description.downcase == "big")
          if content.product_description.downcase == "regular" && reg.present? && reg > 0
            op[:builder].tag!("fc-per-unit", fc_per_unit.present? ? (fc_per_unit)*2 : fc_per_unit)
          elsif (content.product_description.downcase == "arjun" || content.product_description.downcase == "p2" || content.product_description.downcase == "big") && arj.present? && arj > 0
            op[:builder].tag!("fc-per-unit", fc_per_unit.present? ? (fc_per_unit)*4 : fc_per_unit)
          end
        end
        if content.product_description.downcase != "regular" && (content.product_description.downcase != "arjun" && content.product_description.downcase != "p2" && content.product_description.downcase != "big") && oth > 0
	  other_per_unit = total/tot_num if (tot_num != nil && total != nil && tot_num > 0 && total > 0)
	  op[:builder].tag!("fc-per-unit", other_per_unit)
        end
        ci = ConsignmentInvoice.where(lr_id: content.try(:lr_id), delivery_order_number: content.try(:delivery_order_number)).first if content.try(:delivery_order_number).present?
        if ci.present?
          op[:builder].tag!("invoice-date", TranstechHelper.notify_date_without_time(ci.try(:invoice_date)))
          op[:builder].tag!("invoice-number", ci.try(:invoice_number))
 end
freight_charge = content.lr.freight_charge_lines.select{ |l| l.try(:rating_rule).try(:product_category_id).present? && l.try(:rating_rule).try(:product_category_id) == content.try(:product_category_id) }
        op[:builder].tag!("rate", freight_charge.size == 1 ? freight_charge.last.try(:unit_charge).to_f * content.units.to_f : '')
        @invoice.to_xml(skip_instruct: true, only: {})
 end

     _xml_product_details = Proc.new do |op, rec|
        @reg, @arj, @oth = 0, 0, 0
        if rec.is_a?(Lr)
          pd = rec.lr_contents.map(&:product_description).map(&:downcase).flatten
	  Rails.logger.info("BITSGOA01 : pd: #{pd}")
	  #@reg, @arj = pd.count("regular"), pd.count("arjun")+pd.count("p2") if pd.present?
          #@arj = @arj * 2
          #@oth = pd.size - (@reg + @arj)
          if pd.present?
             @reg = @reg + pd.count("regular")
	     @arj = @arj +  pd.count("arjun") + pd.count("p2") + pd.count("big")
             @oth = @oth + (pd.size >= (@reg + @arj) ? pd.size - (@reg + @arj) : 0)
             Rails.logger.info("BITSGOA1 : oth #{@oth}, reg: #{@reg}, arj: #{@arj}, pd.size: #{pd.size}")
	  end
          
	        # rec.lr_contents.select(&:inventory_reference).each do |content|
          #   content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_detail], root: 'product_detail')
          # end
        lr_challan = rec&.challan
        Rails.logger.info "----------------cost_plus_logic-----------------#{lr_challan.inspect}--------#{rec.inspect}"
        #filtered_charges = lr_challan&.get_charge_line_items&.reject { |c| c.description == "igst_tax" } if lr_challan.present?
        @filtered_charges = lr_challan&.get_charge_line_items&.reject { |c| ["igst_tax", "cgst_tax", "sgst_tax"].include?(c.description) } if lr_challan.present?
        if @filtered_charges.present?
          rec.lr_contents.select(&:inventory_reference).each_with_index do |content, index|
            content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs: [_xml_product_detail], root: 'product_detail')

            charge = @filtered_charges[index] # Get the corresponding charge
            if charge && charge&.total_charge != 0
              op[:builder].tag!("lr-charges") do
                op[:builder].tag!("charge", charge&.total_charge.to_f.round(2))
              end
            end
          end
        else
          rec.lr_contents.select(&:inventory_reference).each do |content|
            content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_detail], root: 'product_detail')
          end
        end
        elsif rec.is_a?(Challan)
          manifest = Manifest.where(number: rec.try(:trip_number)).last
          if manifest.present?
	    Rails.logger.info("BITSGOA02 .......................")
            manifest.lrs.each do |lr|
              pd = lr.lr_contents.map(&:product_description).map(&:downcase).flatten
              if pd.present?
		      Rails.logger.info("pd size = #{pd.size}")
                       Rails.logger.info("oth = #{@oth}, reg = #{@reg}")

                @reg = @reg + pd.count("regular")
		@arj = @arj + pd.count("arjun")+pd.count("p2")+pd.count("big")
	      	@oth = @oth + (pd.size >= (@reg + @arj) ? pd.size - (@reg + @arj) : 0)
                Rails.logger.info("BITSGOA2 : oth #{@oth}, reg: #{@reg}, arj: #{@arj}, pd.size: #{pd.size}")
	      end
            end
	    @reg = @reg * 2
            @arj = @arj * 4
            manifest.lrs.each do |lr|
              lr.lr_contents.select(&:inventory_reference).each do |content|
                content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_detail], root: 'product_detail')
              end
            end
          end
        else
	  Rails.logger.info("BITSGOA03 .............")
          rec.lrs.each do |lr|
            pd = lr.lr_contents.map(&:product_description).map(&:downcase).flatten
	    Rails.logger.info("BITSGOA03........ : pd: #{pd}")
            if pd.present?
		      Rails.logger.info("oth = #{@oth}, reg = #{@reg}")

              @reg = @reg + pd.count("regular")
	      @arj = @arj + pd.count("arjun")+pd.count("p2")+pd.count("big")
	      @oth = @oth + (pd.size >= (@reg + @arj) ? pd.size - (@reg + @arj) : 0) 
              Rails.logger.info("BITSGOA3 : oth #{@oth}, reg: #{@reg}, arj: #{@arj}, pd.size: #{pd.size}")
	    end
          end
          @reg = @reg * 2
          @arj = @arj * 4
          rec.lrs.each do |lr|
 lr.lr_contents.select(&:inventory_reference).each do |content|
              content.to_xml(builder: op[:builder], skip_instruct: true, only: {}, procs:[_xml_product_detail], root: 'product_detail')
            end
          end
        end
	Rails.logger.info("BITSGOA4 : reg: #{@reg}, arj: #{@arj}, oth: #{@oth}")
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
     
     def new_date_of_delivery
    end


 def invoice_header_level_xml(xml, rec, is_vendor=false, is_customer=false)
      xml.tag!('show-advance-paid', rec.show_advance_paid?)
      xml.tag!('invoice-date', TranstechHelper.notify_date_without_time(rec.invoice_date))
      year = rec.try(:invoice_date)&.year
      month = rec.try(:invoice_date)&.month
      if year && month
        start_year = month >= 4 ? year : year - 1
        end_year = start_year + 1
        xml.tag!('invoice-date-fin-year', "#{start_year}-#{end_year}")
      end
      # xml.tag!('invoice-date-fin-year', "#{rec.try(:invoice_date).year}-#{rec.try(:invoice_date).year + 1}")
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

      #manual address for the rail =>Mahindra Logistics Limited 10th Floor, Arena Space, Plot No.20, JVLR Road, Near Majas Bus Depot, Jogeshwari (East), Mumbai - 400060
      xml.tag!('vendor-address-code-rail', '10th Floor Arena Space,')
      xml.tag!('vendor-address-line1-rail', 'Plot No.20, JVLR Road,')
      xml.tag!('vendor-address-line2-rail', 'Near Majas Bus Depot, Jogeshwari (East),')
      xml.tag!('vendor-address-line3-rail', 'Mumbai - 400060')
      xml.tag!('vendor-state-rail', 'Maharashtra')
      xml.tag!('vendor-state-code-rail', '27')

      xml.tag!('cst-number', rec.vendor.try(:cst_number))
      xml.tag!('st-number', rec.vendor.try(:st_number))
      xml.tag!('tin', rec.vendor_facility.try(:tin) || rec.vendor_address.try(:tin))
      xml.tag!('logo',rec.vendor.try(:logo))
      xml.tag!('logo-small',rec.vendor.try(:logo, :small))
      xml.tag!('vendor-gst-number',rec.vendor_address.try(:gst_no))
      xml.tag!('vendor-pan-no', rec.try(:vendor_pan_number))
      xml.tag!('vendor-address-text',rec.vendor_address.try(:address))

      xml.tag!('customer-cst-number', rec.customer.try(:cst_number))
      xml.tag!('customer-st-number', rec.customer.try(:st_number))
 xml.tag!('customer-tin', rec.customer_facility.try(:tin) || rec.customer_address.try(:tin))
      xml.tag!('customer-gst-number', rec.customer_gst_number)
      xml.tag!('customer-pan-number', rec.try(:customer_pan_number))
      xml.tag!('service-provider-address-text',ServiceProvider.find(rec.vendor_id).try(:address_text))
      xml.tag!('transport-orders-count',rec.transport_orders.count)
      xml.tag!("proforma-invoice", rec.prepared? ? 'PROFORMA ': '')
      xml.tag!('hsn-sac-number', rec.hsn_code) #new
      xml.tag!('hsn-sac-number-rail', '996512') #new
      xml.tag!('invoice-submitted-date', TranstechHelper.notify_date_without_time(rec.closed? ? rec.try(:closed_at) : rec.try(:submitted_at)))
      first_transport_order = rec&.transport_orders&.first
      manifests = if first_transport_order&.respond_to?(:manifests) && first_transport_order.manifests
                    first_transport_order.manifests
                  elsif first_transport_order&.respond_to?(:manifest)
                    [first_transport_order.manifest].compact
                  else
                    []
                  end
      if  manifests.any? { |manifest| manifest&.truck_category&.name&.casecmp('CONVOY')&.zero? }
        xml.tag!('e-invoice-qrcode-url', rec.try(:e_invoice_qrcode_url))
        xml.tag!('e-invoice-number', rec.try(:e_invoice_number))
        xml.tag!('nature-of-service', 'Business Support Services')
        xml.tag!('nature-of-service-rail', 'Transportation of Goods By Rail')
      end
      xml.tag!('sdob-print', @print)
      xml.tag!('customer-ref-number', rec&.customer_ref_number)

      if rec.contract.present?
        xml.tag!('contract-name', @invoice.contract.try(:name))
 xml.tag!('credit-days',@invoice.contract.try(:credit_days))
        xml.tag!('contract-service-code', @invoice.contract_service_code)
        xml.tag!('contract-service-description', @invoice.contract_service.try(:description))
        xml.tag!('cgst-percentage', Gst.tax_based_on(RatingRule::CGST_TAX, rec)  ? Gst.cgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
        xml.tag!('sgst-percentage', Gst.tax_based_on(RatingRule::SGST_TAX, rec)  ? Gst.sgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
        xml.tag!('igst-percentage', Gst.tax_based_on(RatingRule::IGST_TAX, rec)  ? Gst.igst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
        xml.tag!('utgst-percentage',Gst.tax_based_on(RatingRule::UTGST_TAX, rec) ? Gst.utgst(@invoice.contract_service, @invoice.invoice_date)  : 0.0)
        #xml.tag!('gst-payable-under-reverse-charge', Gst.gst_reverse_charge?(@invoice.contract.try(:provided_service), @invoice.invoice_date))
        xml.tag!('gst-payable-under-reverse-charge', @invoice.try(:contract).try(:is_taxable?))
	xml.tag!('cgst-amount', TranstechHelper.notify_price(@invoice.cgst_amount))
        xml.tag!('sgst-amount', TranstechHelper.notify_price(@invoice.sgst_amount))
        xml.tag!('igst-amount', TranstechHelper.notify_price(@invoice.igst_amount))
        xml.tag!("total-invoice-amount", TranstechHelper.notify_price(@invoice.total_invoice_amount))
      end
    end

    def transport_order_level_xml(xml, rec, inner_level=nil)
      xml.tag!("type", rec.type)
      xml.tag!("is-ftl", rec.is_full_load?)
      xml.tag!("id", rec.id)
      xml.tag!("product-invoice-number", rec.invoice_number)
      xml.tag!("lr-trip-number", rec.respond_to?(:manifests) ? rec.manifests&.first&.number : nil) # new for iutn #new_pfizer
      # xml.tag!('invoice-date', TranstechHelper.notify_date_without_time(rec.invoice_date))
      xml.tag!('invoice-date', TranstechHelper.notify_date_without_time(rec.respond_to?(:invoice_date) ? rec.invoice_date : nil))
      xml.tag!("postion", @xml_loop_increment += 1)
      xml.tag!("created-at", TranstechHelper.notify_date_without_time(rec.created_at))
      xml.tag!("delivered-at", TranstechHelper.notify_date_without_time(rec.delivered_at))
      xml.tag!("service-option", rec.try(:provided_service_option).try(:name))
      xml.tag!("comments", rec.delivered_at.present? && rec.eta.present? ? (rec.delivered_at > rec.eta ? "Delayed" : "Ontime") : "-")
      xml.tag!("ref-1", rec.ref1)
      xml.tag!("lr-invoice-number", rec.contents.first.delivery_order_number)
      xml.tag!("lr-inventory-reference", rec&.contents&.first&.inventory_reference)
      xml.tag!("lr-number", rec.number)#new
      #xml.tag!("lr-date-of-delivery", rec.number)#
      xml.tag!("date-of-delivery", TranstechHelper.notify_date_without_time(Lr.where(id:rec&.contents&.first&.lr_id)&.first&.delivered_at))#new
      # xml.tag!("lr-product-category-name", rec&.lr_contents&.first&.product_category_name) #new
      xml.tag!("lr-product-category-name", rec.respond_to?(:lr_contents) ? rec.lr_contents&.first&.product_category_name : nil)
      xml.tag!("consignee-facility-name", rec.consignee_facility_name)#new    
 xml.tag!("consignee-city", rec.consignee_city)#new
      xml.tag!("pod-attachment", rec.try(:pod_attachment).try(:document))
      xml.tag!("pod-file-name", rec.try(:pod_attachment).try(:document_file_name))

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
        inv_ref_count = 0
        manifest.lrs.each {|lr| inv_ref_count += lr.inventory_references.split(",").count} if manifest.lrs.present?
        vehicle = Vehicle.where(registration_number: manifest.try(:vehicle_number)).last
        xml.tag!("vehicle-number", manifest.vehicle_number)
        xml.tag!("truck-type", manifest.truck_category.try(:name))
        xml.tag!("truck-weight", manifest.truck_category.try(:max_weight))
        xml.tag!("reference-number", manifest.try(:reference_number))
xml.tag!("trip-number", manifest.number)
        xml.tag!("origin-name", lane.origin_name)
        xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(manifest.dispatch_time))
         xml.tag!("number-of-packages", manifest.number_of_packages)
        xml.tag!("chasis-number", vehicle.try(:chasis_number)) if vehicle.present?
        xml.tag!("inv-ref-count", inv_ref_count)
      else
        if rec.type == "AttachedVehicleOrder"
          xml.tag!("vehicle-number", rec.attached_vehicle.try(:vehicle).try(:registration_number))
          xml.tag!("truck-type", rec.attached_vehicle.try(:truck_category_name))
          xml.tag!("truck-weight", rec.attached_vehicle.try(:vehicle).try(:truck_category).try(:max_weight))
          xml.tag!("leased-service-provider-name", rec.attached_vehicle.try(:leased_service_provider).try(:name))
          xml.tag!("free-kms", rec.free_and_used_kms[0].to_f.round(2))
xml.tag!("used-kms", rec.free_and_used_kms[1].to_f.round(2))
          xml.tag!("chasis-number", rec.attached_vehicle.try(:vehicle).try(:chasis_number))
        elsif rec.is_full_load?
          xml.tag!("vehicle-number", rec.vehicle.try(:registration_number))
          xml.tag!("truck-type", rec.truck_category.try(:name))
          xml.tag!("truck-weight", rec.truck_category.try(:max_weight))
          xml.tag!("trip-number", rec.requestable.number) if rec.is_a?(Challan) && rec.requestable.is_a?(Manifest)
          xml.tag!("number-of-packages", rec.try(:number_of_packages))
          xml.tag!("chasis-number", rec.vehicle.try(:chasis_number))
          xml.tag!("lr-trip-number", rec.manifests.first.try(:number))
        elsif rec.type != "SuppServiceOrderBill"
          pro_challan_last = rec.procurement_challans.last
          xml.tag!("vehicle-number", pro_challan_last.try(:vehicle).try(:registration_number))
          xml.tag!("truck-type", pro_challan_last.try(:truck_category).try(:name))
          xml.tag!("truck-weight", pro_challan_last.try(:truck_category).try(:max_weight))
          xml.tag!("number-of-packages", rec.try(:number_of_packages))
          xml.tag!("chasis-number", pro_challan_last.try(:vehicle).try(:chasis_number))
        end
        xml.tag!("dispatch-date", TranstechHelper.notify_date_without_time(rec.dispatch_date))
        xml.tag!("dispatch-date-time", TranstechHelper.notify_date(rec.dispatch_date))
        xml.tag!('invoice-total-amount', rec.try(:total_invoice_amount))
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

