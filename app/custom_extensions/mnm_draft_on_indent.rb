class MnmDraftOnIndent
  
   def custom_docket_generation_extended_properties(user)
      { docket_numbers_to_generate: 5, docket_number_generation_trigger_level: 2 }
   end

   def custom_manifest_extended_properties(manifest)
      {lr_number_generation_type: Lr::LR_NUMBER_GENERATION_TYPE_SYSTEM}
   end

   def create_unassigned_or_draft_lr(event)
     Rails.logger.info "MNMCreateLrOnIndentBooking: create_unassigned_lr, event_id = #{event.try(:id)}, eventable_id = #{event.try(:eventable_id)}"
     indent = event.try(:eventable)
     return unless indent.is_a?(Quote) && (indent.system_request_type.blank? || indent.system_request_type.try(:upcase) == "CONSIGNMENT") && indent.requestable.blank? && indent.lrs.blank? && !indent.is_ftl?
     Lr.transaction do
       indent.consignment_contents.each do |c|  
         unless c.product_id.present?        
     c.product_id = Product.find_product([indent.shipper, indent.try(:creator).try(:company)], c.description).try(:id)
   end
   if c.unit_type != c.product.try(:unit_type)
           c.unit_type = c.product.try(:unit_type)
   end
   c.save if c.changes.present?
       end
       lr = Lr.build_lr_from_quote(indent)
       #is_draft = !lr.outsourced?
       #lr.assign_attributes({should_generate_lr_number: !is_draft, draft_lr: is_draft})
       lr.assign_attributes({should_generate_lr_number: true})
       lr.build_lr_contents(indent)
       #lr.build_or_fetch_transport_order_extension({draft: true}) if lr.draft_lr
       if indent.volume.present? || indent.volume.to_f >= 0.0
        lr.volume = indent.volume
        lr.volume_measure = indent.volume_measure
        lr.set_volume_updated_manually_flag(true)
       end
       lr.creator_id = indent.creator_id
       lr.try(:assign_service_lane)
       #Rails.logger.info "MNM Serving Origin Facility #{lr.id} - #{lr.service_lane.try(:id)} - value = #{lr.serving_facility_at_origin_id} IF #{lr.try(:service_lane).try(:origin_facility_id).presence || (lr.try(:service_lane).present? && lr.try(:service_lane_stop_ids).try(:first))}"
       lr.serving_facility_at_origin_id = lr.try(:service_lane).try(:origin_facility_id).presence || lr.try(:service_lane_stop_ids).try(:first).presence || lr.serving_facility_at_origin_id if lr.service_lane.present?
       lr.save!

       if SidekiqWorker.is_worker_active?(MarkConsignmentsCreatedWorker)
        Rails.logger.info("MarkConsignmentsCreatedWorker: updating quote #{indent.id} via Sidekiq")
        MarkConsignmentsCreatedWorker.perform_async(indent.id)
       else
        Rails.logger.info("Fallback to DelayedJob for mark_as_consignments_created! on quote #{indent.id}")
        indent.send_later(:mark_as_consignments_created!)
      end


     end
   end

  def update_movement_on_lr_create(params)
    lr = params[:lr]
    Rails.logger.info "MNM update_movement_on_lr_create LR: #{lr.id}"
    if lr.consignor_address.try(:tags) && lr.consignor_address.present? && lr.consignor_address.tags.where(tag: "iutn_plant").present? && lr.consignee_address.present? && lr.consignee_address.tags.where(tag: "iutn_plant").present?
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "IUTN"

    ## Condition2 From Supplier to Plant/ WH
    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "supplier").present? && (lr.consignee_address.tags.where(tag: "iutn_plant").present? or lr.consignee_address.tags.where(tag: "warehouse").present?)
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Inbound"

    ## Condition3 From Plant to Supplier/ WH/ CD 

    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "iutn_plant").present? && (lr.consignee_address.tags.where(tag: "supplier").present? or lr.consignee_address.tags.where(tag: "warehouse").present? or lr.consignee_address.tags.where(tag: "crossdock").present?)
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Inbound" 
      
    ## Condition4 From Supplier to CD
    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "supplier").present? && lr.consignee_address.tags.where(tag: "crossdock").present?
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Crossdock"

    ## Condition5 From CD to CD
    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "crossdock").present? && lr.consignee_address.tags.where(tag: "crossdock").present?
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Crossdock"

    ## Condition6 From CD to Plant/ WH
    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "crossdock").present? && (lr.consignee_address.tags.where(tag: "iutn_plant").present? or lr.consignee_address.tags.where(tag: "warehouse").present?)
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Crossdock"

    ## Condition7 From Supplier to Supplier
    elsif lr.consignor_address.try(:tags).present? && lr.consignor_address.tags.where(tag: "supplier").present? && lr.consignee_address.tags.where(tag: "supplier").present?
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = "Inbound"
    else
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      data = additional_ref.data
      data["Movement_type"] = ""
    end
      additional_ref.data = data
      additional_ref.current_user_id = lr.creator_id
      additional_ref.save  
  end

  def update_shipment_type_on_delivery(params)
    lr = params.is_a?(Lr) ? params : (params.is_a?(Event) ? params.eventable : params[:lr])
    Rails.logger.info "MNM update_shipment_type_on_delivery lr #{lr}"
    return unless lr.is_a?(Lr)
    additional_ref = lr.additional_ref
    additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
    data = additional_ref.data
    regular_services = ["PTL-Normal", "PTL-RAIL-Normal","PTL-AIR-Normal", "FTL-Normal"]
    premium_services = ["FTL-Premium", "PTL-Premium", "PTL-AIR-Premium"]
    if data.key?("shipment_type")
      if lr.provided_service_name.in?(regular_services)
        data["shipment_type"] = "ILS1"
      elsif lr.provided_service_name.in?(premium_services)
        data["shipment_type"] = "ILS3"
      end
      if lr.manifests.try(:last).present?
        if lr.manifests.try(:last).pickup?
          data["shipment_type"] = "INCD"
        elsif lr.manifests.try(:last).try(:line_haul?)
          data["shipment_type"] = "OUCD"
        elsif lr.manifests.try(:last).try(:delivery?)
          data["shipment_type"] = "OUCP"
        end
      end
      additional_ref.current_user_id = lr.creator_id
      additional_ref.save
    end
  end

  def update_on_unload(event)
    Rails.logger.info "Event: #{event.try(:id)} ----- }"
    manifest = event.eventable
    if manifest.try(:delivery?) && !(manifest.try(:pickup?) || manifest.try(:line_haul?))
      manifest.lrs.map(&:quote).flatten.compact.uniq.each do |quote|
        quote.update_attributes!(:status => Request::CLOSED)
        quote.events.build(:occurred_at => Time.current,
                    :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name('Request', Event::CLOSED).try(:id),
                    :event_type  =>  Event::CLOSED)
      end
    end
    return if manifest.try(:delivery?) && !(manifest.try(:pickup?) || manifest.try(:line_haul?))
    manifest.lrs.each do |lr|
       # 461511 (id) is service provider of "MLL M&M INBOUND" on qa & prod
       next if (lr.consignee_address_id == event.event_location_facility_id || lr.consignor_address_id == event.event_location_facility_id) && lr.try(:service_provider).try(:id) != 461511
      Rails.logger.info "Event: #{event.try(:id)} ----- #{lr.number}"
    Lr.transaction do
      old_lr = lr
      cr_lr = Lr.new(old_lr.attributes.except("id","number", "is_closed", "state", "outsourced_from_lr_id","invoice_id","contract_id"))
      cr_lr.state = Lr::CREATED
      cr_lr.number_of_pieces = old_lr.number_of_pieces
      cr_lr.current_location_facility_id = old_lr.current_location_facility_id.presence || old_lr.consignee_address_id
      cr_lr.invoice_number    = old_lr.invoice_number
      cr_lr.consignment_value = old_lr.consignment_value
      cr_lr.ref1 = old_lr.ref1
      cr_lr.ref2 = old_lr.ref2
      cr_lr.consignor_company_name = event.event_location_facility&.company&.name
      cr_lr.consignor_company_id   = event.event_location_facility.try(:company_id)
      cr_lr.consignor_name    = old_lr.consignor_name
      cr_lr.consignor_phone   = old_lr.consignor_phone
      cr_lr.consignor_email   = old_lr.consignor_email
      cr_lr.consignor_address_id    = event.event_location_facility_id
      cr_lr.consignor_address_line1 = event.event_location_facility.try(:address_line1)
      cr_lr.consignor_address_line2 = event.event_location_facility.try(:address_line2)
      cr_lr.consignor_address_line3 = event.event_location_facility.try(:address_line3)
      cr_lr.consignor_city          = event.event_location_facility.try(:city)
      cr_lr.consignor_state         = event.event_location_facility.try(:state)
      cr_lr.consignor_pin           = event.event_location_facility.try(:pin)
      cr_lr.serving_facility_at_origin_id = event.event_location_facility_id
      cr_lr.service_lane_id     = nil
      cr_lr.ready_for_pickup_at = DateTime.current
      cr_lr.service_provider_id = old_lr.service_provider_id
      cr_lr.creator_id          = old_lr.creator_id
      old_lr.consignment_invoice.each do |ci|
        cr_lr.consignment_invoice.new(ci.attributes.except('id', 'lr_id'))
        #_ci.invoice_number = ci.invoice_number.split('-').count > 1 ? ci.invoice_number.split('-').first + '-' + "#{ci.invoice_number.split('-').last.to_i + 1}" : ci.invoice_number + '- 1' 
      end
      old_lr.lr_contents.each do |lc|
        cr_lr.lr_contents.new(lc.attributes.except('id', 'lr_id'))
      end
      #cr_lr.consignment_invoice.new(invoice_number: cr_lr.invoice_number,invoice_date: Time.now,invoice_value: cr_lr.consignment_value,added_by: "manual")
      cr_lr.extn_attrs = nil
      cr_lr.skip_duplicate_invoice_check = true
      cr_lr.should_generate_lr_number =true
      cr_lr.current_location_facility_id = event.event_location_facility_id
      Rails.logger.info("##Unload ext9660705 : before cr_lr save: #{cr_lr.inspect}")
      cr_lr = update_consignee_address(cr_lr,manifest,event)
      if cr_lr.save
        Rails.logger.info("##Unload ext9660706 : successfully saved new current Lr: #{cr_lr.inspect}")
      else
       error = cr_lr.errors.full_messages
       Rails.logger.info("##Unload ext9660707 : cr_lr failed to save :: error: #{error}")
      end
      Rails.logger.info("##Unload ext1 : after cr_lr save:")
      old_lr.is_drop_to_door = false
      old_lr.ref2 = manifest.try(:number)
      old_lr.save!
      old_lr.instance_variable_set('@can_be_delivered', true)
        # unless old_lr.service_provider.try(:name) == "MLL M&M INBOUND"
          old_lr.record_delivery({
              delivered_at: event.occurred_at,
              delivered_to_contact_name: event.reported,
              current_user_id: event.creator_id,
              delivery_reported_by: "Auto-Deliver",
              delivered_through: "Auto-Deliver On Unload",
              pending_charge_updates: "false",
              skip_late_delivery_reason: true,
              skip_dispatch_date_validation: 'true'
          })
        # end
      end
    end
  end

def update_consignee_address(new_lr, manifest,event)
  if manifest.service_provider.try(:name) == "MLL M&M INBOUND" && new_lr.try(:consignee_address_id) == event.try(:event_location_facility_id)
    quote = manifest.lrs.try(:last).try(:quote)
    facility = quote.try(:destination_coordinate).try(:coordinatable)
    contact_user = facility.try(:contact_user)
    new_lr.consignee_company_name = quote.try(:consignee_company_name)
    new_lr.consignee_company_id = facility.try(:company_id)
    new_lr.consignee_address_id = facility.try(:id)
    new_lr.consignee_pin = facility.try(:pin)
    new_lr.consignee_address_line1 = facility.try(:address_line1)
    new_lr.consignee_address_line2 = facility.try(:address_line2)
    new_lr.consignee_address_line3 = facility.try(:address_line3)
    new_lr.consignee_city = facility.try(:city)
    new_lr.consignee_state = facility.try(:state)
    new_lr.consignee_name = contact_user.try(:name)
    new_lr.consignee_country_code = facility.try(:contact_user_country_code)
    new_lr.consignee_phone = facility.try(:contact_user_phone)
    new_lr.consignee_email = contact_user.try(:email)
    new_lr.consignment_edit_reason_type = ""
    new_lr.reason_notes = ""
    new_lr.is_drop_to_door = true
    Rails.logger.info "Multileg update_consignee_address lr: #{new_lr.inspect}"
    new_lr.save
  end
  return new_lr
end

  def link_customer(event)
    company = event.eventable
    creator_company = Company.find_by_id(461511) #event.try(:creator).try(:employed_by)
    return if creator_company.vendor?(company)
    is_p = creator_company.primary_customer?(company)
    if is_p
      creator_company.secondary_customers.find_in_batches(:batch_size => 50) do |css|
        css.each do |c|
    c.vendor_relationships.create(:customer_id => c.id, :vendor_id => company.id, :is_primary_customer => false) unless c.vendor_relationships.where(:customer_id => c.id, :vendor_id => company.id).present? 
        end
      end
    else
      creator_company.primary_customers.find_in_batches(:batch_size => 50) do |css|
        css.each do |c|
    company.vendor_relationships.create(:customer_id => company.id, :vendor_id => c.id, :is_primary_customer => false) unless company.vendor_relationships.where(:customer_id => company.id, :vendor_id => c.id).present?
        end
      end
      company.facilities.update_all(is_ship_from_address: true, is_ship_to_address: true)
    end
  end

  def validate_pickup_request(params)
    quote = params[:quote]
    Rails.logger.info("validate_pickup_request params: #{params}")
    return if quote.blank?
    return unless quote.pickup_request_type == "CONSIGNMENT"
    quote.errors.add(:base, "Weight Must be Entered") if quote.weight.to_i == 0
    quote.errors.add(:base, "Unit Must be greater than 0") if quote.contents.try(:map){|q| q.try(:units)}.try(:sum).to_i == 0
    quote.errors.add(:base, "Request Date/Ready for pickup on Date Must be present") unless quote.ready_for_pickup_at.present?
    #quote.errors.add(:base, "Reference Number is mandatory") unless quote.invoice_number.present?
    product_ids_selected_if_inventory_tracking(quote)
  end

  def product_ids_selected_if_inventory_tracking(quote)
    contents = quote.contents
    missing_products, static_uom_products = [], []
    contents.each do |content|
      product = content.product.presence || Product.find_product([quote.shipper, quote.creator.try(:company), Company.transtech].compact.uniq, content.description)
      if product.blank?
        missing_products << content.product_name.presence || '""'
      elsif product.unit_type != content.unit_type && !content.product.uom_can_be_overridden
        static_uom_products << content.product_name.presence || '""'
      end
    end
    if missing_products.present?
      quote.errors.add(:base, "Invalid products selected: #{missing_products.join(', ')}")
    elsif static_uom_products.present?
      quote.errors.add(:base, "Unit type cannot be modified for the products: #{static_uom_products.join(', ')}")
    end
  end

  def validate_sec_on_fac(params)
    fac = params[:facility]
    company = fac.try(:company)
    creator_company = Company.find_by_id(461511) #company.try(:creator).try(:company).presence || params[:user].try(:company)
    return if company.blank? #|| creator_company.try(:id) == 1
    return if creator_company.vendor?(company)
    return if creator_company == company
    is_p = creator_company.primary_customer?(company)
    Rails.logger.info("validate_sec_on_fac params: #{params} fac: #{fac.try(:id)} company #{company.try(:id)} creator_company #{creator_company} is_p #{is_p} count: #{company.facilities.count}")
    return if is_p
    return if company.facilities.count < 1
    fac.errors.add(:base, "One Company One Facility Allowed")
  end

  def validate_sec_co(params)
    company = params[:company]
    creator_company = Company.find_by_id(461511) #company.try(:creator).try(:company).presence || params[:user].try(:company)
    Rails.logger.info("validate_sec_co params: #{params} company #{company.try(:id)} creator_company #{creator_company.try(:id)}")
    return if creator_company.vendor?(company)
    is_p = creator_company.primary_customer?(company)
    return if is_p
    if creator_company.secondary_customers.where(code: company.try(:code)).present?
      company.errors.add(:base, "Company Code is already in Use")
    end
  end

end