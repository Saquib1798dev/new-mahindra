load "#{Rails.root.to_s}/lib/shipx/gst.rb"
module ChargeCalculation

  def advance_hire_amount
    freight_charge.to_f * advance_hire_percentage.to_f / 100.0
  end

  def get_charge_line_items
    charge_line_items.sort { |x,y| x.sequence_number.to_i <=> y.sequence_number.to_i } # To ensure cache is used.
  end

  def generate_sequence_number(line_items, diff=10, from=1)
    i = from
    ch_desc = RatingRule.charge_types.sort_by { |k, v| [v[:sequence], v[:id]] }.map(&:first)
    line_items = line_items.select{|c| !c.destroyed?}
    line_items.sort_by{|li| ch_desc.index(li.description) || 999999 }.map { |c| c.record_timestamps = false unless c.changed?; c.sequence_number = i*diff; i = i+1; c }
  end

  def add_new_charge_line_items(charge, rules_and_contents_map, for_full_load=nil)
    Rails.logger.info "start charge line items---------"
    Rails.logger.info "---------add_new_charge_line_items 1-----------#{rules_and_contents_map.inspect}"
    rateable = self.is_a?(TransportOrder) ? self : self.request
    Rails.logger.info "---------add_new_charge_line_items 2-----------#{rateable.inspect}"
    array = []
    for_full_load = rateable.is_full_load if for_full_load.nil?
    # add base freight charge lines
    if charge.present? && contract_id.present?
      Rails.logger.info "---------add_new_charge_line_items 3-----------#{charge.inspect}---#{contract_id.inspect}"
      array.push(*build_base_charge_line_items(rules_and_contents_map))
    elsif !self.is_a?(SuppServiceOrderBill)
      if for_full_load
        Rails.logger.info "---------add_new_charge_line_items 4-----------#{for_full_load.inspect}"
        d = rateable.distance_with_no_precision
        array << charge_line_items.build(:description => RatingRule::FREIGHT_CHARGE,
                                :unit_measure => RatingRule::ABSOLUTE,
                                :fixed => false,
                                :unit_charge => 0,
                                :units => d,
                                :estimated_units => d,
                                :total_charge => 0,
                                :read_only => false)
      else
        Rails.logger.info "---------add_new_charge_line_items 5-----------#{rateable.inspect}"
        #weight_method = ("chargable_weight_in_" + rateable.weight_measure.downcase).to_sym
        weight_method = ("chargable_weight_in_" + rateable.weight_measure&.downcase).to_sym if rateable.weight_measure.present?
        chargable_weight = weight_method.present? ? rateable.send(weight_method) : nil
        array << charge_line_items.build(:description => RatingRule::FREIGHT_CHARGE,
                                :unit_measure => rateable.weight_measure,
                                :fixed => false,
                                :unit_charge => 0,
                                :units => chargable_weight,
                                :estimated_units => chargable_weight,
                                :total_charge => 0,
                                :read_only => false)
      end
    end

    # add detention for ftl like
#    if rateable.is_like_ftl?
#      detention_charges, detention_read_only, chargeable_detention_days = detention_charges_and_days
#      array << charge_line_items.build(:description => RatingRule::DETENTION_CHARGE,
#                                :unit_measure => DAYS,
#                                :fixed => false,
#                                :unit_charge => detention_charges,
#                                :units => chargeable_detention_days,
#                                :estimated_units => chargeable_detention_days,
#                                :total_charge => 0,
#                                :read_only => detention_read_only,
#                                :rating_rule_id => detention_read_only ? rating_rule.id : nil) # right now detention charge is in freight_charge
#    end

    # add addnl charges from contract
    if charge.present? && contract_id.present?
      Rails.logger.info "---------add_new_charge_line_items 6-----------#{charge.inspect}---#{contract_id.inspect}"
      array.push(*build_addnl_charge_line_items_from_contract(additional_charge_types))
      array.push(*detention_charge_if_required(array)) if rateable.is_like_ftl?
      array.push(*shipment_minimum_charge_offset(array)) if self.is_a?(TransportOrder)
    elsif self.is_a?(SuppServiceOrderBill) && contract_id.present?
      Rails.logger.info "---------add_new_charge_line_items 7----------#{contract_id.inspect}"
      array.push(*build_addnl_charge_line_items_from_contract(additional_charge_types))
      array.push(*shipment_minimum_charge_offset(array)) if self.is_a?(TransportOrder)
    else
      Rails.logger.info "---------add_new_charge_line_items 8----------#{rateable.inspect}"
      # add non contract charges
      array.push(*build_non_contract_charge_line_items(additional_charge_types)) # if no contract add all charges
      array.push(*detention_charge_if_required(array)) if rateable.is_like_ftl?
    end
    Rails.logger.info "end charge line items---------"
    Rails.logger.info "---------add_new_charge_line_items 9----------#{rateable.inspect}"
    array.push(*build_tax_charge_line_item(array)) if self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?

    array = generate_sequence_number(array)

  end

  def build_base_charge_line_items_old(rules_and_contents_map)
    array = []
    Rails.logger.info "---------------------1 rules_and_contents_map #{rules_and_contents_map.inspect} -----#{self.inspect}"
    if rules_and_contents_map.present?
      rateable_obj = self.is_a?(Response) ? self.request : self
      Rails.logger.info "---------------------2 rules_and_contents_map rateable_obj #{rules_and_contents_map.inspect} -----#{rateable_obj.inspect}"
      rules_and_contents_map.each do |rule, rateable_hash|
        rateable_contents = rateable_hash[RATEABLE_CONTENTS]
        Rails.logger.info "---------------------rules_and_contents_map rateable_contents #{rateable_contents.inspect}"
        orig_total_charge = rateable_hash[RATEABLE_CHARGE]
        unit_measure      = rule.unit
        units             = rule.rateable_units(rateable_obj, rateable_contents)

        effective_date    = rateable_obj.respond_to?(:transaction_date) ? rateable_obj.transaction_date : Time.now
        _contract         = contract.inherited_from_contract.presence || contract

        total_charge_without_min = rule.min_charges?(orig_total_charge) ? units.to_f * rule.charge_per_unit.to_f + rule.fixed_charges.to_f : orig_total_charge
        rev_total_charge  = _contract.freight_revision_charge_for(total_charge_without_min, effective_date, units)
        rev_total_charge  = rule.min_charges.to_f.round(2) if rev_total_charge.to_f.round(2) <= rule.min_charges.to_f.round(2)
        rev_total_charge  = rule.max_charges.to_f.round(2) if rule.max_charges.to_f > 0.0 && rev_total_charge.to_f.round(2) >= rule.max_charges.to_f.round(2)
        rev_unit_charge   = orig_total_charge.to_f.round(2) != rev_total_charge.to_f.round(2) && units > 0 ? ((rev_total_charge - rule.fixed_charges.to_f)/ units).to_f.round(2) : rule.unit_charge

        cl = charge_line_items.build(:description => RatingRule::FREIGHT_CHARGE,
                                     :unit_measure => unit_measure,
                                     :fixed => false,
                                     :unit_charge => rev_unit_charge,
                                     :units => units,
                                     :estimated_units => units,
                                     :total_charge => orig_total_charge,
                                     :rating_rule_id => rule.id,
                                     :is_minimum_charge => rule.min_charges?(rev_total_charge),
                                     :fixed_charge => rule.fixed_charges,
                                     :read_only => true)
        cl.build_content_and_charge_line(rateable_contents, rateable_obj)
        array << cl
      end
    end
    array
  end

  def build_base_charge_line_items(rules_and_contents_map)
    array = []
    Rails.logger.info "Logger 1 ➜ Starting build_base_charge_line_items | rules_and_contents_map: #{rules_and_contents_map.inspect}"
    if rules_and_contents_map.present?
      rateable_obj = self.is_a?(Response) ? self.request : self
      Rails.logger.info "Logger 2 ➜ rateable_obj determined: #{rateable_obj.inspect}"
      rules_and_contents_map.each do |rule, rateable_hash|
        Rails.logger.info "Logger 3 ➜ Processing rule: #{rule.inspect} | rateable_hash: #{rateable_hash.inspect}"
        rateable_contents = rateable_hash[RATEABLE_CONTENTS]      
        orig_total_charge = rateable_hash[RATEABLE_CHARGE]
        unit_measure      = rule&.unit
        units             = rule&.rateable_units(rateable_obj, rateable_contents)

        Rails.logger.info "Logger 4 ➜ rateable_contents: #{rateable_contents.inspect}"
        Rails.logger.info "Logger 5 ➜ orig_total_charge: #{orig_total_charge.inspect}"
        Rails.logger.info "Logger 6 ➜ unit_measure: #{unit_measure.inspect}, units: #{units.inspect}"


        effective_date    = rateable_obj.respond_to?(:transaction_date) ? rateable_obj.transaction_date : Time.now
        _contract         = contract.inherited_from_contract.presence || contract
        Rails.logger.info "Logger 7 ➜ effective_date: #{effective_date} | _contract: #{_contract.inspect}"

        total_charge_without_min = rule&.min_charges?(orig_total_charge) ? units.to_f * rule&.charge_per_unit.to_f + rule&.fixed_charges.to_f : orig_total_charge
        Rails.logger.info "Logger 8 ➜ total_charge_without_min: #{total_charge_without_min.inspect} | min_charges?: #{rule&.min_charges?(orig_total_charge).inspect}"

        rev_total_charge  = _contract.freight_revision_charge_for(total_charge_without_min, effective_date, units)
        Rails.logger.info "Logger 9 ➜ rev_total_charge (before min/max cap): #{rev_total_charge.inspect}"

        # rev_total_charge  = rule&.min_charges.to_f.round(2) if rev_total_charge.to_f.round(2) <= rule&.min_charges.to_f.round(2)
        # rev_total_charge  = rule&.max_charges.to_f.round(2) if rule&.max_charges.to_f > 0.0 && rev_total_charge.to_f.round(2) >= rule&.max_charges.to_f.round(2)
        # rev_unit_charge   = orig_total_charge.to_f.round(2) != rev_total_charge.to_f.round(2) && units > 0 ? ((rev_total_charge - rule&.fixed_charges.to_f)/ units).to_f.round(2) : rule&.unit_charge

        if rev_total_charge.to_f.round(2) <= rule&.min_charges.to_f.round(2)
          rev_total_charge = rule&.min_charges.to_f.round(2)
          Rails.logger.info "Logger 10 ➜ Applied min_charges: #{rev_total_charge.inspect}"
        end

        if rule&.max_charges.to_f > 0.0 && rev_total_charge.to_f.round(2) >= rule&.max_charges.to_f.round(2)
          rev_total_charge = rule&.max_charges.to_f.round(2)
          Rails.logger.info "Logger 11 ➜ Applied max_charges: #{rev_total_charge.inspect}"
        end

        rev_unit_charge = (orig_total_charge.to_f.round(2) != rev_total_charge.to_f.round(2) && units > 0) ?
                            ((rev_total_charge - rule&.fixed_charges.to_f)/ units).to_f.round(2) :
                            rule&.unit_charge
        Rails.logger.info "Logger 12 ➜ rev_unit_charge: #{rev_unit_charge.inspect} | rule.unit_charge: #{rule&.unit_charge.inspect}"
        cl = charge_line_items.build(:description => RatingRule::FREIGHT_CHARGE,
                                     :unit_measure => unit_measure,
                                     :fixed => false,
                                     :unit_charge => rev_unit_charge,
                                     :units => units,
                                     :estimated_units => units,
                                     :total_charge => rev_total_charge,
                                     :rating_rule_id => rule&.id,
                                     :is_minimum_charge => rule&.min_charges?(rev_total_charge),
                                     :fixed_charge => rule&.fixed_charges,
                                     :read_only => true)
        cl.build_content_and_charge_line(rateable_contents, rateable_obj)
        Rails.logger.info "Logger 13 ➜ Created charge_line_item: #{cl.inspect}"
        array << cl
      end
    end
    array
  end

  def build_non_contract_charge_line_items(charge_type_array)
    array =[]
    rateable_obj = self.is_a?(Response) ? self.request : self
    charge_type_array.each do |charge_type|
      if RatingRule.percentage_by_freight_charge_types.include?(charge_type)
        unit_measure = RatingRule::PERCENTAGE_OF_FREIGHT
        units = RatingRule.base_value_for_percentage(charge_type, rateable_obj, unit_measure)
      elsif RatingRule.percentage_by_value_charge_types.include?(charge_type)
        unit_measure = RatingRule::PERCENTAGE_OF_VALUE
        units = RatingRule.base_value_for_percentage(charge_type, rateable_obj, unit_measure)
      else
        unit_measure = RatingRule.valid_rating_uoms_for(charge_type, shipx_customer).first || RatingRule::ABSOLUTE
        if charge_type == RatingRule::DETENTION_CHARGE
          units = self.respond_to?(:detention_days) ? detention_days : 0
        else
          units = unit_measure == RatingRule::ABSOLUTE ? 1 : 0
        end
      end

      array << self.charge_line_items.build(:description => charge_type,
                              :unit_measure => unit_measure,
                              :fixed => false,
                              :unit_charge => 0,
                              :units => units,
                              :estimated_units => units,
                              :total_charge => 0,
                              :read_only => false)

    end
    array
  end

  def build_addnl_charge_line_items_from_contract(charge_types_super_set)
    return [] if contract.blank?
    array = []
    [contract, contract.additional_charge_inherited_from_contract].compact.each do |_contract|
      _contract.configured_additional_charge_types.compact.each do |charge_type|
        next unless charge_types_super_set.include?(charge_type)
        items = build_addnl_charge_line_item_from_contract(charge_type, _contract).try(:compact)
        array.push(*items) if items.present?
        charge_types_super_set.reject! { |elem| elem == charge_type }
      end
    end
    array
  end

  def build_addnl_charge_line_item_from_contract(charge_type, _contract=nil, obj=self)
    if contract.present?
      _contract        = contract unless _contract.present?
      rateable_obj     = obj.is_a?(Response) ? obj.request : obj
      facility_category_ids = RatingRule.facility_category_ids_for(rateable_obj, charge_type)
      if self.is_a?(SuppServiceOrderBill)
        rating_rules   = RatingRule.find_rating_rules_for_service_bills(charge_type, _contract.id, rateable_obj, facility_category_ids, [rateable_obj.facility_id, rateable_obj.executed_facility_id], rateable_obj.contents_service_item_ids)
      else
        lane_service_ids = _contract.uniq_lane_services.map(&:id)
        tc_id            = rateable_obj.respond_to?(:truck_category_id) ? rateable_obj.truck_category_id : nil
        rating_rules     = RatingRule.find_rating_rules(charge_type, _contract.id, lane_service_ids, rateable_obj, facility_category_ids, rateable_obj.product_category_ids, tc_id)
      end

      rules_and_charges = accumulated_charge_for_addnl_charge_type(charge_type, rateable_obj, rating_rules) if rating_rules.present?
      return rules_and_charges.map{|rule_charge, rules, units, contents| build_charge_line_item_from_rule(rules, rule_charge, charge_type, rateable_obj, units, contents) } if rules_and_charges.present?
    end
    nil
  end

  def accumulated_charge_for_addnl_charge_type(charge_type, rateable_obj, rating_rules)
    return nil unless rating_rules.present?
    return charge_for_addnl_charge_type(charge_type, rateable_obj, rating_rules) unless requires_accumulation?(charge_type, rateable_obj, rating_rules)

    rules = []
    _contents = []
    rule_charge = 0
    rule_units = 0
    rateable_obj.sub_rateables.each do |sub_rateable|
      rules_and_charges = charge_for_addnl_charge_type(charge_type, sub_rateable, rating_rules)
      rules_and_charges.each do |charge, rule, units, contents|
        if rule.present?
          rules << rule
          _contents << contents
          rule_charge += charge
          rule_units += units
        end
      end
    end
    [[rule_charge, rules.compact, rule_units, _contents.compact]]
  end

  def charge_for_addnl_charge_type(charge_type, rateable_obj, rating_rules)
    retrn = []
    already_rated = []
     rating_rules.each do |rule|
       input_product_category_id = rateable_obj.respond_to?(:product_category_ids) && rateable_obj.product_category_ids.include?(rule.product_category_id) ? rule.product_category_id : nil
       input_service_item_id =  rateable_obj.is_a?(SuppServiceOrderBill) && rateable_obj.contents_service_item_ids.include?(rule.service_item_id) ? rule.service_item_id : nil
       criteria = input_product_category_id.blank? && input_service_item_id.blank? ? "default_prouduct_category" : "product_categories"
       if rule.is_selectable?(rateable_obj, charge_type, input_product_category_id, criteria, input_service_item_id, already_rated )
         begin
           rule_charge, _contents, _units = rule.rate(rateable_obj, input_product_category_id, criteria , input_service_item_id, already_rated)
           retrn << [rule_charge, rule, _units, _contents]
           already_rated.push(*_contents)
           break if rateable_obj.contents.sort_by{|c| c.id} == already_rated.sort_by{|c| c.id}
         rescue Exception => e
           # dont do anything
           #logger.info "######### Exception #{e.inspect}, rating_rule_id: #{rule.id} could not rate transport order #{obj.id} for #{charge_type}, skipping.."
         end
       end
     end
     return retrn
  end

  def requires_accumulation?(charge_type, rateable_obj, rating_rules)
    !rateable_obj.is_a?(Lr) && 
    rating_rules.present? && rating_rules.map(&:facility_category_id).compact.present? && 
    rating_rules.select(&:unit_is_absolute?).blank? &&
    rateable_obj.respond_to?(:sub_rateables) && rateable_obj.sub_rateables.present?
  end


  def build_tax_charge_line_item(charge_line_array)
    return [] unless self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?
    tax_exempt, tax_exempt_reason = self.can_exempt_tax?(charge_line_array) if self.respond_to?(:can_exempt_tax?)
    logger.info "######### build_tax_charge_line_item line 318 #{tax_exempt.inspect} #{tax_exempt_reason.inspect}..."
    if tax_exempt
      logger.info "######### build_tax_charge_line_item line 325 inside if"
      self.is_a?(TripOrder) ? self.manifest.create_general_event({description: "Tax exempted - reason: #{tax_exempt_reason}"}) : self.create_general_event({description: "Tax exempted - reason: #{tax_exempt_reason}"}) if self.id.present?
      []
    else
      logger.info "######### build_tax_charge_line_item line 327 inside else"

    Gst.is_gst?(tax_service, charges_application_date)  ? gst_tax(charge_line_array) :
                                                     service_tax_with_cess(charge_line_array)
    end
  end

  def service_tax_with_cess(charge_line_array)
    array = []
    tax = tax_for(charge_line_array)
    array << build_tax_or_cess_charge_line_item(RatingRule::SERVICE_TAX, tax)
    if ChargeHelperMethods.tax_rate(self, RatingRule::FREIGHT_CHARGE) > 0.00
      _cess1_name = cess1_name
      _cess2_name = cess2_name
      array << build_tax_or_cess_charge_line_item(_cess1_name, cess1_for(charge_line_array).to_f) if _cess1_name.present?
      array << build_tax_or_cess_charge_line_item(_cess2_name, cess2_for(charge_line_array).to_f) if _cess2_name.present?
    end
    array
  end

  def gst_tax(charge_line_array)
    array = []
    return array if invoice.blank? && contract.blank?
    _contract = Contract.new(invoice_from_id: contract.try(:invoice_from_id).presence || self.service_provider.primary_facility.try(:id), invoice_to_id:contract.try(:invoice_to_id).presence || self.shipper.primary_facility.try(:id))
    if Gst.is_utgst_applicable?(invoice.presence || _contract, tax_service)
      cgst_tax = cgst_tax_for(charge_line_array)
      utgst_tax = utgst_tax_for(charge_line_array)
      array << build_tax_or_cess_charge_line_item(RatingRule::CGST_TAX, cgst_tax)
      array << build_tax_or_cess_charge_line_item(RatingRule::UTGST_TAX, utgst_tax)
    elsif Gst.is_sgst_applicable?(invoice.presence || _contract, tax_service)
      cgst_tax = cgst_tax_for(charge_line_array)
      sgst_tax = sgst_tax_for(charge_line_array)
      array << build_tax_or_cess_charge_line_item(RatingRule::CGST_TAX, cgst_tax)
      array << build_tax_or_cess_charge_line_item(RatingRule::SGST_TAX, sgst_tax)
    else
      igst_tax = igst_tax_for(charge_line_array)
      array << build_tax_or_cess_charge_line_item(RatingRule::IGST_TAX, igst_tax)
    end
    array
  end

  def build_tax_or_cess_charge_line_item(name, amount)
    charge_line_items.build(:description => name,
                            :unit_measure => RatingRule::ABSOLUTE,
                            :fixed => true,
                            :unit_charge => amount,
                            :units => 0,
                            :estimated_units => 0,
                            :total_charge => amount,
                            :is_minimum_charge => false,
                            :is_tax_line => true,
                            :read_only => true)
  end

  def build_charge_line_item_from_rule(rules, rule_charge, charge_type, rateable_obj, _units =nil, _contents=[])
    return nil if rules.blank?

    if rules.is_a?(Array)
      unit_measure = RatingRule::ABSOLUTE
      units = 1
      rule_id = rules.first.id
      unit_charge = rule_charge
      is_minimum_charge = false
      fixed_charge = 0
      notes = nil
    else
      unit_measure = rules.unit
      units = _units.presence || rules.rateable_units(rateable_obj)
      rule_id = rules.id
      unit_charge = rules.unit_charge
      is_minimum_charge = rules.min_charges?(rule_charge)
      fixed_charge = rules.fixed_charges
      notes = rules.set_notes(rateable_obj)
    end

    # cl = charge_line_items.build(:description => "charge_type",
    cl = charge_line_items.build(:description => charge_type,
                                  :unit_measure => unit_measure,
                                  :fixed => false,
                                  :unit_charge => unit_charge,
                                  :units => units,
                                  :estimated_units => units,
                                  :total_charge => rule_charge,
                                  :rating_rule_id => rule_id,
                                  :is_minimum_charge => is_minimum_charge,
                                  :fixed_charge => fixed_charge,
                                  :read_only => true,
                                  :notes => notes)
    cl.build_content_and_charge_line(_contents, rateable_obj)
    cl
  end

  def shipment_minimum_charge_offset(charge_lines_from_contract)
    return [] if contract.blank?

    array = []
    [contract, contract.additional_charge_inherited_from_contract].compact.each do |_contract|
      items = build_addnl_charge_line_item_from_contract(RatingRule::SHIPMENT_MINIMUM_CHARGE, _contract)
      next if items.blank?
      items.each do |item|
        charge_offset = item.total_charge - total_charges_for(charge_lines_from_contract)
        if charge_offset > 0
          item.is_minimum_charge = false if charge_offset < item.total_charge
          item.total_charge = charge_offset
          item.unit_charge = charge_offset
          array << item
        else
          charge_line_items.pop.destroy
        end
      end
      break # already found min charge rules
    end
    array
  end

  def detention_charge_if_required(charges_array)
    #for backward compatibility
    array = []
    if charges_array.detect{|cl| cl.description == RatingRule::DETENTION_CHARGE}.blank?
      detention_charges, detention_read_only, chargeable_detention_days = detention_charges_and_days
      array << charge_line_items.build(:description => RatingRule::DETENTION_CHARGE,
                                :unit_measure => DAYS,
                                :fixed => false,
                                :unit_charge => detention_charges,
                                :units => chargeable_detention_days,
                                :estimated_units => chargeable_detention_days,
                                :total_charge => (detention_charges.to_f * chargeable_detention_days.to_i).round(2),
                                :read_only => detention_read_only,
                                :rating_rule_id => detention_read_only ? rating_rule.id : nil) # right now detention charge is in freight_charge
    end
    array
  end

  def unit_measure_list(line_item)
    _shipx_customer = shipx_customer if self.respond_to?(:shipx_customer)
    RatingRule.valid_rating_uoms_for(line_item.description, _shipx_customer, self.contract.try(:defined_by))
#    if line_item.description == TransportOrder::DETENTION_CHARGE[:description]
#      [DAYS]
#    elsif line_item.description == TransportOrder::FOHV_CHARGE[:description] || line_item.description == TransportOrder::ROV_CHARGE[:description]
#      [PERCENTAGE]
#    else
#      ftl = self.is_a?(TransportOrder) ? is_full_load : is_full_load_response
#      if ftl
#        RatingRule::FULL_LOAD_UNITS
#      else
#        RatingRule::PARTIAL_LOAD_UNITS_FOR_EDIT - unit_measures_to_be_deleted
#      end
#    end
  end

  def unit_measures_to_be_deleted
    if @unit_measures_to_be_deleted.blank?
      w_measure = self.is_a?(TransportOrder) ? weight_measure : request.weight_measure
      if w_measure == Quote::KGS
        @unit_measures_to_be_deleted = [Quote::TONNES]
      elsif w_measure == Quote::TONNES
        @unit_measures_to_be_deleted = [Quote::KGS]
      end
      #@unit_measures_to_be_deleted.push(*RatingRule::CARTONS_AND_UNITS)
    end
    @unit_measures_to_be_deleted
  end

  def detention_charges_and_days
    if rating_rule.present?
      detention_charges         = rating_rule.detention_charges
      detention_charges         = detention_charges.present? && detention_charges > 0 ? detention_charges : 0
      detention_read_only       = detention_charges > 0
      _detention_days           = self.respond_to?(:detention_days) ? detention_days : 0
      [detention_charges, detention_read_only, _detention_days]
    else
      #format: [detention_charges, detention_read_only, chargeable_detention_days]
      _detention_days           = self.respond_to?(:detention_days) ? detention_days : 0
      [0, false, _detention_days]
    end
  end

  def rate_by_criteria(contract, rateable_obj, criteria)
    selectable_rules = contract.selectable_freight_rules(rateable_obj, criteria)
    return [nil, nil] unless selectable_rules.present? && contract.is_selectable?(rateable_obj, criteria, selectable_rules)
    begin
      contract.rate(rateable_obj, criteria, selectable_rules)
    rescue Exception => e
      logger.info "######### Exception #{e.inspect} contract_id: #{contract.id} could not rate #{self.class.name} #{self.id}, skipping.."
      [nil, nil]
    end
  end

  def filter_contracts_by_extension(contracts)
    return [] unless contracts.present?
    _participants = self.respond_to?(:participants) ? participants : []
    ext_contracts = ExtensionManager.call_extension(:filter_contract_on_rate, _participants, contracts: contracts, chargable: self)
    ext_contracts.nil? ? contracts : ([ext_contracts].flatten.compact.uniq & contracts)
  end

  def rate
    t0 = Time.current
    logger.info "######### Rating started #{self.class.name} #{self.id}..."
    rateable_obj            = self.is_a?(Response) ? self.request : self
    return [nil,nil] if rateable_obj.blank?
    product_category_ids    = rateable_obj.product_category_ids.presence || []

    c, rules_and_contents_map = nil, nil

    adhoc_valid_contract = (self.is_a?(TransportOrder) && self.vehicle_id.present? && self.is_full_load ? service_provider.valid_adhoc_attached_vehicle_contract(self) : nil)
    return rate_by_adhoc_vehicle(adhoc_valid_contract) if adhoc_valid_contract.present?
    valid_contracts = find_valid_contracts_for_rate
    valid_contracts = valid_contracts.reject {|d| d unless d&.original_shipper_group_id.eql? self&.lane&.company_group_id} if self&.lane&.company_group_id.present?
    Rails.logger.info "rate default logger 1 =>>>> #{self.inspect}---#{valid_contracts.inspect}----#{self&.lane&.company_group_id}"
    valid_contracts = filter_contracts_by_extension(valid_contracts)
    Rails.logger.info "rate default logger 2 =>>>> #{self.inspect}---#{valid_contracts.inspect}----#{self&.lane&.company_group_id}"

    if self.is_a?(SuppServiceOrderBill)
      if valid_contracts.present? 
        self.contract_id = valid_contracts.first&.id
      else
        logger.info("######## Could not rate #{self.class.name} #{self.id} ...")
        self.contract_id = nil
      end
        return [nil, nil]
    end
    
    Thread.current[:facility_map_cache] = Hash.new
    Thread.current[:contract_uoms_map] = Hash.new
    rated_by_contract = nil

    # try to rate matching  product categorories 
    if product_category_ids.compact.size > 0
      valid_contracts.each do |contract|
        c, rules_and_contents_map = rate_by_criteria(contract, rateable_obj, 'product_categories')
        rated_by_contract = contract if c.present?
        break if c.present?
      end
    end

    # rate by default product category
    unless c.present?
      valid_contracts.each do |contract|
        c, rules_and_contents_map = rate_by_criteria(contract, rateable_obj, 'default_prouduct_category')
        rated_by_contract = contract if c.present?
        break if c.present?
      end
    end
    Rails.logger.info "rate default logger 3 =>>>> #{rated_by_contract.inspect}-#{c.inspect}--#{valid_contracts.inspect}----#{self&.lane&.company_group_id}"
    if c.present?
      first_rating_rule = rules_and_contents_map.keys.first
      self.rating_rule_id = first_rating_rule.try(:id) if rules_and_contents_map.size == 1
      self.contract_id  = rated_by_contract.try(:id).presence || first_rating_rule.try(:contract_id)
    else
      logger.info "######### Could not rate #{self.class.name} #{self.id}..."
      self.rating_rule_id = nil
      self.contract_id    = nil
    end
    logger.info "######### Rating completed #{self.class.name} #{self.id} [#{Time.current - t0}]----#{c.inspect}---#{rules_and_contents_map.inspect}"
    Thread.current[:facility_map_cache] = Hash.new
    Thread.current[:contract_uoms_map] = Hash.new
    return [c, rules_and_contents_map]
  end

  def rate_distibution_for_group
    trip_order = self.manifests&.first&.trip_order
    t0 = Time.current
    logger.info "######### Rating started #{self.class.name} #{self.id}..."
    rateable_obj            = self.is_a?(Response) ? self.request : self
    return [nil,nil] if rateable_obj.blank?
    Rails.logger.info "Logger 1 -> ----#{rateable_obj}---#{trip_order.inspect}"
    c, rules_and_contents_map = nil, nil
    valid_contracts = trip_order.contract
    if valid_contracts.blank?
      Rails.logger.warn "TripOrder contract not found for TripOrder: #{trip_order&.id}"
      return [nil, nil] # Exit early if no contract present
    end
    self.contract_id = valid_contracts.id
    Rails.logger.info "Logger 2 -> ----#{valid_contracts.inspect}"
    Rails.logger.info "Logger 3 -> #{'-' * 20}valid_contracts:#{valid_contracts.inspect}#{'-' * 20}"
    self.rating_rule_id = valid_contracts.rating_rules&.first&.id
    rules_and_contents_map = build_rateable_hash_for_group(valid_contracts)
    rateable_charge = rules_and_contents_map.dig(rating_rule, "rateable_charge")
    Rails.logger.info "Logger 4 -> #{'-' * 20}rules_and_contents_map:#{rules_and_contents_map.inspect}#{'-' * 20}"
    return [rateable_charge, rules_and_contents_map]
  end

  def build_rateable_hash_for_group(valid_contracts)
    # Fetch the first rating rule
    rating_rule = valid_contracts.rating_rules.first

    # Fetch LR contents from the rating rule
    lr_contents = self.lr_contents
    lr_weight = self.weight
    trip_order = self.manifests&.first&.trip_order
    trip_weight = (trip_order.weight_measure.eql? "Tonnes") ? trip_order.weight * 1000 : trip_order.weight
    total_freight =  trip_order&.charges
    total_freight = if total_freight.is_a?(Hash)
                      total_freight["freight_charge"].to_f
                    else
                      total_freight.to_f
                    end
    # Calculate the rateable charge
    if invoice_value_billing?

      Rails.logger.info "Billing logic: [LR ID: #{self.id}] Billing logic type is Invoice Value is: #{self&.contract&.billing_logic_type}"
      lr_invoice_values = self&.consignment_invoices&.pluck(:invoice_value).map { |i| i.to_f }.inject(:+)
      Rails.logger.info "Billing logic: Total LR invoice value: #{lr_invoice_values&.inspect}"
      trip_invoice = self&.manifests&.last.lrs.map{|i| i.consignment_invoices.map{|j| j.invoice_value}}
      Rails.logger.info "Billing logic: Total Trip invoice value1: #{trip_invoice&.inspect}"
      
      trip_invoice_values = trip_invoice.flatten.map { |i| i.to_f }.inject(:+)
      Rails.logger.info "Billing logic: Total Trip invoice value2: #{trip_invoice_values&.inspect}"
      Rails.logger.info "Billing logic: Total freight: #{total_freight&.inspect}"
      
      rateable_charge = (lr_invoice_values.to_f / trip_invoice_values.to_f ) * total_freight
    else
      rateable_charge = (lr_weight.to_f / trip_weight.to_f) * total_freight
    end
    Rails.logger.info "#{'-' * 20}valid_contracts:#{valid_contracts.inspect} rateable_charge:#{rateable_charge.inspect}#{'-' * 20} "
    # Construct the nested hash with the desired structure
    rateable_contents = {
      rating_rule => {
        "rateable_charge" => rateable_charge.round(2), # Rounded to two decimals
        "rateable_contents" => lr_contents
      }
    }
    return rateable_contents
  end

  def invoice_value_billing?
    self&.contract.present? && self&.contract&.billing_logic_type == "Invoice Value"
  end

  # def find_valid_contracts_for_rate
  #   customer_contracts, general_contracts = service_provider.valid_contracts_for(self)
  #   mediator_contracts, mediator_general_contracts = mediator.present? ? mediator.valid_contracts_for(self) : [[],[]]
  #   customer_contracts + mediator_contracts + mediator_general_contracts + general_contracts
  # end

  def find_valid_contracts_for_rate
    # Check if manifests are present and the company group ID is not present
    if self.respond_to?(:manifests) && self&.manifests&.first&.trip_order&.lane&.company_group_id.present?
      trip_order = self.manifests&.last&.trip_order
      return [] if trip_order.blank?

      # Use the manifest as the rateable object for finding contracts
      customer_contracts, general_contracts = service_provider.valid_contracts_for(trip_order)
      mediator_contracts, mediator_general_contracts = trip_order.mediator.present? ?
                                                        trip_order.mediator.valid_contracts_for(trip_order) :
                                                        [[], []]
    else
      # Use the default rateable object
      customer_contracts, general_contracts = service_provider.valid_contracts_for(self)
      mediator_contracts, mediator_general_contracts = mediator.present? ?
                                                        mediator.valid_contracts_for(self) :
                                                        [[], []]
    end

    # Combine all the valid contracts
    customer_contracts + mediator_contracts + mediator_general_contracts + general_contracts
  end

  def update_charges(params, user=nil)
    Rails.logger.info "==> Starting update_charges for #{self.class.name} ID: #{self.id}"
    Rails.logger.info("inside  update_charges1:#{params.inspect}")
    self.class.shipx_transaction do
      tc = 0.0
      new_base_charge = 0.0
      freight_charge_changed = false
      tax_lines = []
      Rails.logger.info "Logger 1 => update_charges Cleaning up empty charge line items..."
      params['charge_line_items_attributes'].delete_if{|k,v| v['description'].blank?}
      charge_line_items_attributes = params.delete('charge_line_items_attributes')
      if charge_line_items_attributes.present?
        Rails.logger.info("inside update_charges2:#{charge_line_items.inspect}")
        cl_ids_from_screen = charge_line_items_attributes.values.map{|arr| arr["id"]}.select(&:present?).map(&:to_i)
        Rails.logger.info("inside update_charges3:#{cl_ids_from_screen.inspect}")
        if charge_line_items.present? && (cl_ids_from_screen - charge_line_items.map(&:id)).present?
          Rails.logger.info "Logger 2 => update_charges Charge line items mismatch. Raising exception."
          raise ShipxException.new("Error while updating the charges. Please try again", self)
        end
      end
      if charge_line_items_attributes.present?
        Rails.logger.info("inside  update_charges5:#{charge_line_items_attributes.inspect}")
        charge_line_items_attributes.each do |k, v|
          line_item = charge_line_items.detect {|cl| cl.id == v["id"].to_i}
          Rails.logger.info "Logger 3 => update_charges Processing line item: #{line_item&.id || 'new'} - #{v['description']}"
          v['unit_charge'] = 0 if v['unit_charge'].blank?
          v['units']       = v['units'].to_f.ceil if v['description'] == RatingRule::DETENTION_CHARGE
          orig_total_charge = v['total_charge'].to_f
          if v['unit_measure'] == RatingRule::ABSOLUTE
            # there's this requirement to show Absolute in unit measure list first, but I build charges with units as distance so that I can support selection of units and calculate charges in  javascript and show,
            # undoing that here. business rules are weird no? or my charge calculation techinque is weird :D
            v['units'] = 1 if v['units'].blank? || v['units'].to_f > 0
            new_total_charge = v['unit_charge'].to_f
            new_total_charge = v['total_charge'].to_f  if v['description'] == RatingRule::FREIGHT_CHARGE ###Update by sandeep
            Rails.logger.info("inside  update_charges6:#{new_total_charge.inspect}")
          elsif RatingRule.percentage_unit_types.include?(v['unit_measure'])
            v['units'] = 0 if v['units'].blank?
            new_total_charge = v['unit_charge'].to_f * v['units'].to_f / 100.0
            Rails.logger.info("inside  update_charges7:#{new_total_charge.inspect}")
          else
            v['units'] = 0 if v['units'].blank?
            new_total_charge = v['unit_charge'].to_f * v['units'].to_f
            Rails.logger.info("inside  update_charges8:#{new_total_charge.inspect}")
          end
          new_total_charge += v['fixed_charge'].to_f
          Rails.logger.info("inside  update_charges9:#{orig_total_charge.inspect}")
          Rails.logger.info("inside  update_charges10:#{new_total_charge.inspect}")
          if orig_total_charge.round(2) != new_total_charge.round(2)
            Rails.logger.info "Logger 4 => update_charges Charge changed from #{orig_total_charge} to #{new_total_charge}"
            if v['is_minimum_charge'] == '1' || v['is_minimum_charge'] == true
              if orig_total_charge > new_total_charge
                new_total_charge = orig_total_charge 
              else
                v['is_minimum_charge'] = '0'
                _max_charge = line_item&.rating_rule&.max_charges.to_f
                new_total_charge = _max_charge > 0.0 && _max_charge < new_total_charge ? _max_charge : new_total_charge
              end
            elsif line_item&.is_maximum_charge?
              if orig_total_charge < new_total_charge
                new_total_charge = orig_total_charge
              else
                _min_charge = line_item&.rating_rule&.min_charges.to_f
                new_total_charge = _min_charge > 0.0 && _min_charge > new_total_charge ? _min_charge : new_total_charge
                v['is_minimum_charge'] = '1'
              end
            elsif new_total_charge > line_item&.rating_rule&.max_charges.to_f && line_item&.rating_rule&.max_charges.to_f > 0.0
               new_total_charge = line_item&.rating_rule&.max_charges.to_f
            end
          end
          new_total_charge = -1 * new_total_charge if ChargeHelperMethods.is_penalty?(line_item.try(:description).presence||v[:description])
          Rails.logger.info("inside  update_charges11:#{new_total_charge.inspect}")
          v.merge!('total_charge' => new_total_charge.round(2))
          if self.is_a?(TransportOrder) && v['description'] == RatingRule::FREIGHT_CHARGE
            new_base_charge += new_total_charge
            freight_charge_changed = true 
            Rails.logger.info("inside  update_charges26:#{new_base_charge.inspect}")
          end
          if line_item.present?
            Rails.logger.info("inside  update_charges12:#{line_item.inspect}")
            v.delete('id')
            _chargeable = line_item.chargeable.is_a?(TripOrder) ? line_item.chargeable.manifest : line_item.chargeable
            Rails.logger.info "Logger 5 => update_charges Creating general event for charge update: #{line_item.display_description}"
            _chargeable.create_general_event({description: "#{line_item.display_description} total changed from #{line_item.total_charge} to #{v['total_charge']}", creator_id: user.try(:id)}, Event::UPDATED) if line_item.total_charge.to_f != v['total_charge'].to_f && _chargeable.respond_to?(:create_general_event)
            Rails.logger.info("inside  update_charges13:#{line_item.inspect}")
            Rails.logger.info("inside  update_charges14:#{v.inspect}")
            line_item.update_attributes!(v)  ### Fail
          else
            Rails.logger.info "Logger 6 => update_charges Creating new line item with data: #{v.inspect}"
            #self.charge_line_items.create!(v)
            line_item = self.charge_line_items.build(v)
            # Rails.logger.info("inside  update_charges15:#{line_item.inspect}")
          end
          tax_lines << line_item if RatingRule::TAXES.include?(line_item.description)
          Rails.logger.info("inside  update_charges16:#{tax_lines.inspect}")
        end
      end
      self.base_charge = new_base_charge.round(2) if self.respond_to?(:base_charge=)
      #if freight has changed..then we should recompute other line items which are % Freight
      Rails.logger.info("inside  update_charges27:#{freight_charge_changed.inspect}")
      if freight_charge_changed
        Rails.logger.info "Logger 7 => update_charges Freight charge changed. Recomputing dependent charges..."
        recompute_percentage_freight_lines!(self.charge_line_items)
        #should also recompute associated SO charges when freight is updated on transport order
        sos = self.supplementary_service_orders if self.respond_to?(:supplementary_service_orders)
        Rails.logger.info("inside  update_charges17:#{sos.inspect}")
        if sos.present?
          Rails.logger.info "Logger 8 => update_charges Processing supplementary service orders for rate recompute"
          sos.each do |so|
            if so.customer_supplementary_service_order_bill.present?
              customer_bill = so.customer_supplementary_service_order_bill
              Rails.logger.debug "Logger 9 => Queueing ComputeRateAndSaveWorker for Customer Bill ID: #{customer_bill.id}"
              if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
                ComputeRateAndSaveWorker.perform_async(customer_bill&.class.name, customer_bill&.id)
              else
                so.customer_supplementary_service_order_bill&.send_later(:compute_rate_and_save) if so.customer_supplementary_service_order_bill.present?
              end
            end
            if so.vendor_supplementary_service_order_bill.present?
              vendor_order_bill = so.vendor_supplementary_service_order_bill
              Rails.logger.debug "Logger 10 => Queueing ComputeRateAndSaveWorker for Customer Bill ID: #{customer_bill.id}"
              if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
                ComputeRateAndSaveWorker.perform_async(vendor_order_bill&.class.name, vendor_order_bill&.id)
              else
                so.vendor_supplementary_service_order_bill&.send_later(:compute_rate_and_save) if so.vendor_supplementary_service_order_bill.present?
              end
            end
          end
        end
      end
      
      #Tax should be recalculated
      if self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?
        Rails.logger.info "Logger 11 => update_charges Evaluating tax lines..."
        tax_lines = self.charge_line_items.select(&:is_tax_line?) if tax_lines.empty?
        Rails.logger.info("inside  update_charges18:#{tax_lines.inspect}")
       if tax_lines.empty?
        Rails.logger.info "Logger 12 => update_charges Building new tax charge line item"
        build_tax_charge_line_item(self.charge_line_items)
       else
         charge_lines_without_tax_lines = self.charge_line_items - tax_lines
         tax_exempt, tax_exempt_reason  = self.can_exempt_tax?(charge_lines_without_tax_lines) if self.respond_to?(:can_exempt_tax?)
          Rails.logger.info "Logger 13 => update_charges Tax exemption applied. Reason: #{tax_exempt_reason}"
         Rails.logger.info("inside  update_charges19:#{tax_exempt.inspect}")
         Rails.logger.info("inside  update_charges20:#{tax_exempt_reason.inspect}")
         # if tax_exempt
         if tax_exempt && !tax_exempt_reason.nil? ##Rolback by sandeep
          Rails.logger.info("inside if update_charges20-1: #{tax_lines.inspect}")
          self.is_a?(TripOrder) ? self.manifest.create_general_event({description: "Tax exempted - reason: #{tax_exempt_reason}"}) : self.create_general_event({description: "Tax exempted - reason: #{tax_exempt_reason}"})
          tax_lines.map(&:destroy)
          self.charge_line_items.reject!{|cl| tax_lines.map(&:id).include?(cl.id) }
         else
          Rails.logger.info "Logger 14 => Recomputing tax for charge line items"
          Rails.logger.info("inside else update_charges20-2")
          Rails.logger.info("inside else update_charges20-2: #{self.charge_line_items.inspect}")
          recompute_tax!(self.charge_line_items)
          # Rails.logger.info("inside  update_charges21")
         end
       end
      end
      #calculate the total charge here
      tc = self.charge_line_items.map{|line_item| line_item&.total_charge.to_f}.sum.round(2)
      Rails.logger.info "Logger 15 => Total charge after update: #{tc}"
      Rails.logger.info("inside  update_charges22:#{tc.inspect}")
      if self.is_a?(TransportOrder)
        #self.create_or_update_transport_order_extension!({is_market_vehicle: true}) if (self.total_charge != tc) && !self.market_vehicle?
        params.merge!(:total_charge => tc)
      else
        params.merge!(contract_id: nil)
        self.complete! if self.initialized?
        params.merge!(:total => tc)
      end
      Rails.logger.info("inside  update_charges23:#{params.inspect}")
      params.merge!(:draft_lr => self.draft?) if self.is_a?(Lr)
      Rails.logger.info "Logger 16 => Generating sequence number for charge line items"
      #always call this at the end after all charges are updated/added
      generate_sequence_number(self.charge_line_items)
      Rails.logger.info("inside  update_charges24:#{params.inspect}")
      update_attributes!(params)
      recompute_tax!(self.charge_line_items)  ###Rolback by sandeep
      Rails.logger.info("inside  update_charges25:#{params.inspect}")
    end
    if (self.class.name.eql? 'TripOrder') && (self&.lane&.company_group_id.present?) && self&.contract&.original_shipper_group_id.present?
      self.lrs.each(&:delete_and_recompute_charges)
    end
    Rails.logger.info "Logger 17 => <== Finished update_charges for #{self.class.name} ID: #{self.id}"
  end

  def add_new_charge_line_item!(params, recoverable=nil, current_user=nil)
    return unless params.present?
    charge_line_item_attributes = params
    Lr.transaction do
      charge_revision_details = []
      charge_revision_check = []
      chargeable_line_items = []
      charge_line_item_attributes.each do |k, v|
        v['unit_charge'] = 0 if v['unit_charge'].blank?
        v['units']       = v['units'].to_f.ceil if v['description'] == RatingRule::DETENTION_CHARGE
        if v['unit_measure'] == RatingRule::ABSOLUTE
          v['units'] = 1 if v['units'].blank? || v['units'].to_f > 0
          new_total_charge = v['unit_charge'].to_f
        elsif RatingRule.percentage_unit_types.include?(v['unit_measure'])
          v['units'] = 0 if v['units'].blank?
          new_total_charge = v['unit_charge'].to_f * v['units'].to_f / 100.0
        else
          v['units'] = 0 if v['units'].blank?
          new_total_charge = v['unit_charge'].to_f * v['units'].to_f
        end
  
        new_total_charge = -1 * new_total_charge if ChargeHelperMethods.is_penalty?(v[:description])
        v['total_charge'] = new_total_charge.round(2)
        chargeable_line_items << self.charge_line_items.build(v)
      end
      generate_sequence_number(self.charge_line_items)
      #calculate the total charge here
      total_charge = self.set_total_charge(self.charge_line_items)
      raise ShipxException.new("Total charge cannot be negative", self) if total_charge.to_f < 0.0
      recompute_tax!(self.charge_line_items)
      save!
      if recoverable.present?
        recoverable_line_items = []
        recoverable_revision_total_charge = charge_line_item_attributes.map{|k,v| v[:total_charge].to_f }.sum.to_f
        raise ShipxException.new("Total charge of Recoverable cannot be negative", self) if (recoverable.total_charge.to_f + recoverable_revision_total_charge) < 0.0
        charge_line_item_attributes.each do |k,v|
          v['unit_charge'] = 0
          v['total_charge'] = 0
          recoverable_line_items << recoverable.charge_line_items.build(v)
        end
        recoverable.generate_sequence_number(recoverable.charge_line_items)
        recoverable.set_total_charge(recoverable.charge_line_items)
        recoverable.save!

        chargeable_line_items.zip(recoverable_line_items).each do |chargeable_line_item, recoverable_line_item|
          charge_revision_details << { field_id: recoverable_line_item.id, field_name: recoverable_line_item.description, current_unit: recoverable_line_item.units, requested_unit: recoverable_line_item.units, current_unit_measure: recoverable_line_item.unit_measure, current_value: recoverable_line_item.unit_charge, requested_value: chargeable_line_item.unit_charge, requested_for_field_id: chargeable_line_item.id}
          charge_revision_check << recoverable_line_item.description
        end
        recoverable.create_revision_for_new_charges(charge_revision_details, charge_revision_check, self.id, self.class.name, current_user)
      end
    end
  end

  def create_revision_for_new_charges(charge_revision_details, charge_revision_check, requested_for_id=nil, requested_for_type=nil, current_user=nil)
    params = { revision_details: charge_revision_details, revision_check: charge_revision_check }

    @revision_header = RevisionRequestHeader.where(active:true,
                           entityable_type:self.class.base_class.name,
                           entityable_id: self.id,
                           revision_type_id:params[:type_id])

    existing_revision = @revision_header.map{|rrh| rrh.revision_request_details.select{|rrd| params[:revision_check].include?(rrd.field_name) }}.flatten
    raise ShipxException.new("#{existing_revision.map(&:field_name).join(',')} Revision already present", self) if existing_revision.present?

    if params[:revision_details].present?
      create_revision_event = true
      RevisionRequestHeader.create_revision_detail(params, self, create_revision_event, current_user, requested_for_id, requested_for_type)
    end
  end

  def find_and_validate_recoverable(number)
    raise ShipxException.new("Consignment/Trip Number/Service Order Customer Bill Number is mandatory", self) unless number.present?
    recoverable = customer_billables.detect {|lr| lr.number == number}
    recoverable = recoverable.trip_order if recoverable.is_a?(Manifest) && recoverable&.trip_order.present?
    recoverable = recoverable.customer_supplementary_service_order_bill if recoverable.is_a?(SupplementaryServiceOrder) && recoverable.customer_supplementary_service_order_bill.present?
    raise ShipxException.new("Consignment/Trip/SSO Customer Bill# #{number} is not part of challan/service order", self) unless recoverable.present?
    raise ShipxException.new("Consignment/Trip/SSO Customer Bill# #{number} invoice already submitted/closed", self) unless recoverable&.edit_charge?
    raise ShipxException.new("Consignment/Trip# #{number} cannot edit charge", self) unless recoverable&.recompute_charges?

    recoverable
  end

  def delete_and_recompute_charges
    return if defined?(recompute_charges?) && !recompute_charges?  
    self.class.transaction do
      self.lock!
      ChargeLineItem.where(:id => self.charge_line_item_ids).destroy_all
      self.charge_line_items = self.charge_line_items.reject { true }
      self.total_charge = 0.0
      self.blank_out_contract if self.respond_to?(:blank_out_contract)
      save!
      compute_rate_and_save
    end
  end

  def delete_and_recompute_tax_charges
    TransportOrder.transaction do
      self.lock!
      tax_lines = self.charge_line_items.select(&:is_tax_line?)
      charge_lines = self.charge_line_items - tax_lines
      tax_lines.map(&:destroy)
      unless invoice&.tax_exempt?
       charge_lines.push(*build_tax_charge_line_item(charge_lines))
      end
      generate_sequence_number(charge_lines)
      self.set_total_charge(charge_lines)
      save!
    end
  end

  def replace_contract_charge_lines(rules_and_contents_map)
    return [] unless rules_and_contents_map.present? ||  self.is_a?(SuppServiceOrderBill)  #For Service Order: false, true => true => Not return, For non service order: true, false => true, not return, for non service order: false, false => false
    line_items = get_charge_line_items
    freight_charge_line = line_items.detect { |line_item| line_item.description == RatingRule::FREIGHT_CHARGE }
    # TODO: This seems to be weird logic. Need refactoring. There could be more than one freight line
    if freight_charge_line.present?
      if freight_charge_line.manually_updated?
        line_items = line_items.select { |line_item| line_item.is_tax_line? || line_item.rating_rule_id.present? }
      elsif freight_charge_line.rating_rule_id.present? # delete only line from contract
        line_items = line_items.select { |line_item| line_item.is_tax_line? || line_item.freight_charge? || line_item.rating_rule_id.present? }
      end
    end
    if self.is_a?(SuppServiceOrderBill)
      # Not very good idea to just skip the lines which has pending active
      # revision request. We may need to look at this again. Currently
      # adding only for service order. May need to add for other transport
      # orders also later. TODO 
      line_items.reject!{|line_item| (line_item.manually_updated? && line_item.rating_rule_id.present?) || (!line_item.rating_rule_id.present? && !line_item.is_tax_line?) || line_item.has_pending_active_revision_request? }
    end
    line_items.map(&:destroy)
    non_contract_lines = charge_line_items - line_items
    new_lines = build_base_charge_line_items(rules_and_contents_map)
    new_lines.push(*build_addnl_charge_line_items_from_contract(additional_charge_types))
    #new_lines = generate_sequence_number(new_lines, diff=1, from=2)
    to_be_deleted = []
    non_contract_lines.each do |ncl|
      new_line = new_lines.detect { |nl| nl.description == ncl.description && ( ncl.rating_rule_id.present? || ( ncl.total_charge != 0.00 && nl.total_charge == 0.00 ) ) }
      next unless new_line.present?
      if ncl.manually_updated? || (ncl.has_pending_active_revision_request? && self.is_a?(SuppServiceOrderBill)) || new_line.total_charge == 0.00 && ncl.total_charge != 0.00
        new_lines.delete(new_line)
        new_line.destroy
      else
        to_be_deleted << ncl
      end
    end
    non_contract_lines -= to_be_deleted
    to_be_deleted.map(&:destroy)
    new_lines.push(*non_contract_lines)
    new_lines.push(*shipment_minimum_charge_offset(new_lines)) if self.is_a?(TransportOrder)
    new_lines.push(*build_tax_charge_line_item(new_lines)) if self.respond_to?(:tax_line_item_required?) && self.tax_line_item_required?
    generate_sequence_number(new_lines)
  end


  def tax_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.tax_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def cgst_tax_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.cgst_tax_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def sgst_tax_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.sgst_tax_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def igst_tax_for(charge_line_items)
    Rails.logger.info("inside  update_charges30-1:#{charge_line_items.inspect}")
    charge_line_items.map{ |cl| ChargeHelperMethods.igst_tax_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def utgst_tax_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.utgst_tax_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def cess1_name
    _cess1_name, _cess1_rate = ChargeHelperMethods.cess1_details(self.try(:tax_service), RatingRule::FREIGHT_CHARGE, self.try(:charges_application_date))
    _cess1_name.presence
  end

  def cess2_name
    _cess2_name, _cess2_rate = ChargeHelperMethods.cess2_details(self.try(:tax_service), RatingRule::FREIGHT_CHARGE, self.try(:charges_application_date))
    _cess2_name.presence
  end

  def cess1_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.cess1_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def cess2_for(charge_line_items)
    charge_line_items.map{ |cl| ChargeHelperMethods.cess2_amount_for(cl.total_charge, self, cl.description) }.sum.round(2)
  end

  def recompute_percentage_freight_lines!(charge_line_items)
    Lr.transaction do
      new_freight = charge_line_items.select{|line_item| line_item.description == RatingRule::FREIGHT_CHARGE }.map{|line| line.total_charge.to_f}.sum.round(2)
      percentage_freight_lines = charge_line_items.select{|c| c.unit_measure == RatingRule::PERCENTAGE_OF_FREIGHT} 
      percentage_freight_lines.each do |line|
        is_minimum_charge = line.is_minimum_charge?
        orig_total_charge = line.total_charge.to_f.abs #taking care of the penalties with min charge
        new_total_charge = line.unit_charge.to_f * new_freight / 100.0 + line.fixed_charge.to_f
        if orig_total_charge.round(2) != new_total_charge.round(2)
            if line.is_minimum_charge?
              if orig_total_charge > new_total_charge
                new_total_charge = orig_total_charge 
                is_minimum_charge = true
              else
                is_minimum_charge = false
              end
            elsif line&.is_maximum_charge?
              if orig_total_charge < new_total_charge
                new_total_charge = orig_total_charge
              end
            end
          end
        new_total_charge = -1 * new_total_charge if ChargeHelperMethods.is_penalty?(line.try(:description).presence)
        line.update_attributes!("units" => new_freight, "estimated_units"=>new_freight, "total_charge" => new_total_charge.round(2), "is_minimum_charge" => is_minimum_charge)
      end
    end
  end
     
  def recompute_tax!(charge_line_items)
    Lr.transaction do 
      tax_added = 0.0
      _charge_line_items = charge_line_items.select{|c| !c.is_tax_line? }
      tax_line = charge_line_items.select { |c| c.description == RatingRule::SERVICE_TAX }.first
      if tax_line.present?
        tax = tax_for(_charge_line_items).to_f
        tax_added += tax - tax_line.total_charge.to_f
        tax_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
      end

      cgst_line = charge_line_items.select { |c| c.description == RatingRule::CGST_TAX }.first
      if cgst_line.present?
        tax = cgst_tax_for(_charge_line_items).to_f
        tax_added += tax - cgst_line.total_charge.to_f
        cgst_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
      end

      sgst_line = charge_line_items.select { |c| c.description == RatingRule::SGST_TAX }.first
      if sgst_line.present?
        tax = sgst_tax_for(_charge_line_items).to_f
        tax_added += tax - sgst_line.total_charge.to_f
        sgst_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
      end

      utgst_line = charge_line_items.select { |c| c.description == RatingRule::UTGST_TAX }.first
      if utgst_line.present?
        tax = utgst_tax_for(_charge_line_items).to_f
        tax_added += tax - utgst_line.total_charge.to_f
        utgst_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
      end

      igst_line = charge_line_items.select { |c| c.description == RatingRule::IGST_TAX }.first
      Rails.logger.info("inside  update_charges31-1:#{igst_line.inspect}")
      Rails.logger.info("inside  update_charges31-2:#{charge_line_items.inspect}")
      Rails.logger.info("inside  update_charges31-3:#{_charge_line_items.inspect}")
      if igst_line.present?
        tax = igst_tax_for(_charge_line_items).to_f
        tax_added += tax - igst_line.total_charge.to_f
        igst_line.update_attributes!("total_charge" => tax, "unit_charge" => tax)
      end

      cess1_line = charge_line_items.select { |c| c.description == cess1_name }.first
      if cess1_line.present?
        amount = cess1_for(_charge_line_items).to_f
        tax_added += amount - cess1_line.total_charge.to_f
        cess1_line.update_attributes!(total_charge: amount, unit_charge: amount)
      end

      cess2_line = charge_line_items.select { |c| c.description == cess2_name }.first
      if cess2_line.present?
        amount = cess2_for(_charge_line_items).to_f
        tax_added += amount - cess2_line.total_charge.to_f
        cess2_line.update_attributes!(total_charge: amount, unit_charge: amount)
      end
      tax_added
    end
  end

  def computed_tax 
    tax_for(self.charge_line_items)
  end

  def contract_name
    "#{contract.name} (#{contract.provided_service_option_name})" if contract.present? 
  end

  def contract_lane
    rating_rule.try(:lane).try(:name)
  end

end

module ChargeHelperMethods
  def self.number_of_packages_in(contents)
    contents.inject(0) { |sum, content| sum + (content.respond_to?(:units_for_charge) ? content.units_for_charge.to_f : content.units.to_f) }
  end

  def self.contents_for_unit_type(unit_type, contents)
    contents.select { |content| content.unit_type == unit_type }
  end

  def self.contents_for(product_category_id, contents)
    # TODO: For now service order doesn't have category. So, allowing all. Remember contents will differ for service orders as it will be orderlines instead of LrConents
    contents.select { |content| content.is_a?(SupplementaryServiceOrderLine) || content.product_category_id == product_category_id }
  end

  def self.contents_for_service_item(service_item_id, contents)
    contents.select { |content| !content.is_a?(SupplementaryServiceOrderLine) || content.service_item_id == service_item_id }
  end

  def self.tax_amount_for(charge, chargeable, charge_type)
    charge.to_f * self.tax_rate(chargeable, charge_type).to_f / 100.0
  end

  def self.tax_rate(chargeable, charge_type)
    # defined?(chargeable.tax_rate) ? chargeable.tax_rate(charge_type) : 
    self.default_tax_rate(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
  end

  def self.cgst_tax_amount_for(charge, chargeable, charge_type)
    charge.to_f * self.cgst_tax_rate(chargeable, charge_type).to_f / 100.0
  end

  def self.cgst_tax_rate(chargeable, charge_type)
    # defined?(chargeable.cgst_tax_rate) ? chargeable.cgst_tax_rate(charge_type) : 
    self.default_cgst_tax_rate(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
  end

  def self.sgst_tax_amount_for(charge, chargeable, charge_type)
    charge.to_f * self.sgst_tax_rate(chargeable, charge_type).to_f / 100.0
  end

  def self.sgst_tax_rate(chargeable, charge_type)
    # defined?(chargeable.sgst_tax_rate) ? chargeable.sgst_tax_rate(charge_type) : 
    self.default_sgst_tax_rate(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
  end

  def self.igst_tax_amount_for(charge, chargeable, charge_type)
    charge.to_f * self.igst_tax_rate(chargeable, charge_type).to_f / 100.0
  end

  def self.igst_tax_rate(chargeable, charge_type)
    # defined?(chargeable.igst_tax_rate) ? chargeable.igst_tax_rate(charge_type) : 
    self.default_igst_tax_rate(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
  end

  def self.utgst_tax_amount_for(charge, chargeable, charge_type)
    charge.to_f * self.utgst_tax_rate(chargeable, charge_type).to_f / 100.0
  end

  def self.utgst_tax_rate(chargeable, charge_type)
    # defined?(chargeable.utgst_tax_rate) ? chargeable.utgst_tax_rate(charge_type) : 
    self.default_utgst_tax_rate(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
  end

  def self.cess1_amount_for(charge, chargeable, charge_type)
    cess1_name, cess1_rate = self.cess1_details(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
    charge.to_f * cess1_rate.to_f / 100.0
  end

  def self.cess2_amount_for(charge, chargeable, charge_type)
    cess2_name, cess2_rate = self.cess2_details(chargeable.try(:tax_service), charge_type, chargeable.try(:charges_application_date))
    charge.to_f * cess2_rate.to_f / 100.0
  end

  ## default tax_rate
  def self.default_tax_rate(service, charge_type, charges_application_date)
    return 0.0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    tax_rate_hash[:tax_rate].to_f
  end

  def self.cess1_details(service, charge_type, charges_application_date)
    return 0.0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    [tax_rate_hash[:cess1_name], tax_rate_hash[:cess1_rate].to_f]
  end

  def self.cess2_details(service, charge_type, charges_application_date)
    return 0.0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    [tax_rate_hash[:cess2_name], tax_rate_hash[:cess2_rate].to_f]
  end

  def self.default_cgst_tax_rate(service, charge_type, charges_application_date)
    return 0.0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    tax_rate_hash[:cgst_rate].to_f
  end

  def self.default_sgst_tax_rate(service, charge_type, charges_application_date)
    return 0.0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    tax_rate_hash[:sgst_rate].to_f
  end

  def self.default_igst_tax_rate(service, charge_type, charges_application_date)
    return 0 if RatingRule::TAXES.include?(charge_type)
    charges_application_date = Time.current if charges_application_date.nil? 

    tax_rate_hash = tax_rate_hash_for(service, charges_application_date)
    tax_rate_hash[:igst_rate].to_f
  end

  def self.default_utgst_tax_rate(service, charge_type, charges_application_date)
    default_sgst_tax_rate(service, charge_type, charges_application_date)
  end

  def self.tax_rate_hash_for(service, application_date)
    return {} unless service.present? && application_date.present?

    tax_rates_for_service = service.tax_rates

    applicable_date = tax_rates_for_service.keys.select { |d| d <= application_date.to_date }.sort.last
    applicable_date.present? && tax_rates_for_service[applicable_date].presence || {}
  end

  def self.mediator_charge?(charge_type)
    TransportOrder::MEDIATOR_CHARGES.include?(charge_type)
  end

  def self.display_description(charge_type)
    RatingRule.charge_type_descriptions[charge_type].presence || charge_type.to_s.humanize
  end

  def self.is_penalty?(charge_type)
    return false unless charge_type.present?
    RatingRule.penalties.include?(charge_type)
  end
end
