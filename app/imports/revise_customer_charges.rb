class ReviseCustomerCharges < BaseImport
  FIELDS = { 'number'                    => {title: 'Number', mandatory: true, primary: true},
             'service_provider_id'       => {title: 'BA', modifier: proc{|i,x,v| i.get_vendor_id(x, x)}},
             'creator_id'                => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'shipper_id'                => {modifier: proc{|i,x,v| i.shipper_id}}
           }

  CONFIG = { model:         TransportOrder, 
             type:          :transaction, 
             dbaction:      :update,
             dynamic_fields:        true,
             custom_update_action:  :update_charges
           }

  def get_vendor_id(id_or_code, name)
    creator_company.present? && creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def update_charges(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields)
    chargeable = get_chargeable(attrs)
    charge_attrs, remaining_attrs = get_charge_attributes(attrs)
    TransportOrder.transaction do
      validate_for_charge_update(chargeable, charge_attrs, remaining_attrs)
      create_or_update_charge_line_items(chargeable, charge_attrs)
      chargeable.set_total_charge(chargeable.charge_line_items)
      chargeable.save!
    end
  end

  def create_or_update_charge_line_items(chargeable, charge_attrs)
    cl_items = chargeable.charge_line_items.where(is_tax_line: false)
    cl_descriptions = cl_items.select('description').map(&:description)
    last_seq_num = cl_items.select('Max(sequence_number) as max_seq_num').map(&:max_seq_num).last
    charge_attrs = charge_attrs.select{|c| c[:unit_charge].present?}
    update_cl_items, new_cl_items = charge_attrs.partition{|d_cli| cl_descriptions.include?(d_cli[:description])}

    update_cl_items.each do |dynamic_cli|
      cli = cl_items.select { |cl| cl.description == dynamic_cli[:description] }
      raise 'Unable to update multiple charge with same name' if cli.size > 1
      cli = cli.first
      if cli.present?
        _unit_charge, _total_charge = unit_and_total_charge(cli.description, dynamic_cli[:unit_charge])
        cli.update_attributes!({:unit_charge => _unit_charge,
                                :unit_measure => RatingRule::ABSOLUTE,
                                :units => 1,
                                :estimated_units => 1,
                                :total_charge => _total_charge.to_f.round(2),
                                :rating_rule_id => nil,
                                :read_only => false})
      end
    end

    new_cl_items.each do |dynamic_cli|
      last_seq_num += 10
      _unit_charge, _total_charge = unit_and_total_charge(dynamic_cli[:description], dynamic_cli[:unit_charge])
      chargeable.charge_line_items.create(:description => dynamic_cli[:description],
                                          :unit_measure => RatingRule::ABSOLUTE,
                                          :fixed => false,
                                          :unit_charge => _unit_charge,
                                          :units => 1,
                                          :estimated_units => 1,
                                          :total_charge => _total_charge.to_f.round(2),
                                          :rating_rule_id => nil,
                                          :sequence_number => last_seq_num,
                                          :read_only => false)
    end
    if chargeable.respond_to?(:tax_line_item_required?) && chargeable.tax_line_item_required?
      chargeable.charge_line_items.where(is_tax_line: true).delete_all 
      chargeable.build_tax_charge_line_item(chargeable.charge_line_items)
      chargeable.charge_line_items.select{|cl| cl.sequence_number.blank?}.map{|cl| last_seq_num += 10; cl.sequence_number = last_seq_num}
    end
  end

  private

  def get_chargeable(attrs)
    current_user  = User.find_by_id(attrs['creator_id'])
    service_provider_id = attrs['service_provider_id'].presence || current_user.company_id
    chargeable    = Manifest.where(number: attrs['number'], service_provider_id: service_provider_id).last
    if chargeable.blank?
      chargeable  = current_user.company.find_consignment_for(attrs['number'], service_provider_id)
    else
      chargeable  = chargeable.try(:trip_order)
    end
    chargeable
  end

  def get_charge_attributes(attrs)
    charge_attrs, remaining_attrs = [], []
    attrs.each do |k, v| 
      RatingRule.charge_types.each do |charge_type, details| 
        if details[:description].casecmp(k) == 0
          charge_attrs << { description: charge_type, unit_charge: v }
        else
          remaining_attrs << {k => v}
        end
      end
    end
    return charge_attrs, remaining_attrs
  end

  def validate_for_charge_update(chargeable=nil, charge_attrs=nil, remaining_attrs=nil)
    errors = []
    errors << 'Could not find any Lr/TripOrder' unless chargeable.present?
    errors << 'Invalid Charge Type are #{invalid_charges(charge_attrs, remaining_attrs)}' if invalid_charges(charge_attrs, remaining_attrs).present?
    if chargeable.present?
      errors << "Invoice is already submitted for the record" unless chargeable.edit_charge?
      errors << 'Could not update Lr/TripOrder without Contract' if chargeable.try(:contract_id).blank?
      errors << 'Unable to update Cost Plus Model' if chargeable.try(:contract).try(:is_cost_plus_model?)
      errors << 'Unable to update charge for Lr/TripOrder' unless chargeable.try(:automatic_charge_computation_required?) || chargeable.try(:edit_charge?)
      errors << 'Invalid Shipper' unless validate_shipper(chargeable,charge_attrs, remaining_attrs).present?
    end

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0
  end

  def invalid_charges(charge_attrs, remaining_attrs)
    return "" if charge_attrs.blank?
    remaining_attrs.select{|k, v| k.include?('Charge')}.map(&:first).join(", ")
  end

  def validate_shipper(chargeable,charge_attrs, remaining_attrs)
    return "" if charge_attrs.blank?
    remaining_attrs.select{|k, v| k.include?('shipper_id')}.map(&:first).map(&:last).uniq.include?(chargeable.try(&:shipper).id)
  end

end

