module ChargesHelper
  def get_charge_id(str, seq_id)
    "#{str}_#{seq_id.to_s}"
  end

  def other_charge_class(boolean)
    boolean ? 'other_charge' : ''
  end

  def display_property(boolean)
    boolean ? 'display:none' : ''
  end

  def js_function_name(c)
    "#{c.description}_calculator" 
  end

  def display_charge_description(charge_type)
    _desc = ChargeHelperMethods.display_description(charge_type)
    _style = ChargeHelperMethods.is_penalty?(charge_type) && {class: 'charge_description_penalty tipsy_tag', style:'color: crimson', title: 'Discount/Penalty'} || {}
    content_tag(:span, _desc, _style)
  end

  def unit_measure_list_or_value(chargeable, form)
    if form.object.present? && chargeable.present?
      unit_measure_list = chargeable.unit_measure_list(form.object)
      if unit_measure_list.present?
        if unit_measure_list.size > 1
          form.select(:unit_measure, unit_measure_list, {}, {:class => 'unit_measure_list'})
        else
          unit_measure = display_units(unit_measure_list.first)
          form_str = form.hidden_field(:unit_measure, :value => unit_measure)
          safe_empty_string + "#{unit_measure} " + form_str
        end
      end
    end
  end

  def show_ok_if_true(boolean)
    boolean ? image_tag('tick.png', :alt => 'verified') : image_tag('blank.png')
  end

  def chargeable_class(chargeable)
    if chargeable.is_a?(Response)
      return "response"
    elsif chargeable.is_a?(TransportOrder)
      (chargeable.is_a?(Challan) || chargeable.is_secondary) ? 
                  "secondary_transport_order" : "primary_transport_order"
    else
      ""
    end
  end

  def payor_for_payment(chargeable, current_company)
    chargeable.get_payment_payor(current_company)
  end
  def payee_for_payment(chargeable, current_company)
    chargeable.get_payment_payee(current_company)
  end

  def payor_for_receipt(chargeable, current_company)
    chargeable.get_receipt_payor(current_company)
  end
  def payee_for_receipt(chargeable, current_company)
    chargeable.get_receipt_payee(current_company)
  end

  def payor_id_for_payment(chargeable, current_company)
    payor_for_payment(chargeable, current_company).try(:id)
  end
  def payee_id_for_payment(chargeable, current_company)
    payee_for_payment(chargeable, current_company).try(:id)
  end

  def payor_id_for_receipt(chargeable, current_company)
    payor_for_receipt(chargeable, current_company).try(:id)
  end
  def payee_id_for_receipt(chargeable, current_company)
    payee_for_receipt(chargeable, current_company).try(:id)
  end

  def payor_name_for_payment(chargeable, current_company)
    payor_for_payment(chargeable, current_company).try(:name)
  end
  def payee_name_for_payment(chargeable, current_company)
    payee_for_payment(chargeable, current_company).try(:name)
  end

  def payor_name_for_receipt(chargeable, current_company)
    payor_for_receipt(chargeable, current_company).try(:name)
  end
  def payee_name_for_receipt(chargeable, current_company)
    payee_for_receipt(chargeable, current_company).try(:name)
  end

  def show_advance_hire?(chargeable, current_company) 
    chargeable.advance_hire_percentage.to_f > 0.00
  end

  def show_payments?(chargeable, current_company)
    payment_enabled?(chargeable) && [chargeable.mediator_id, chargeable.shipper_id].include?(current_company.id)
  end

  def show_receipts?(chargeable, current_company)
    payment_enabled?(chargeable) && [chargeable.mediator_id, chargeable.service_provider_id].include?(current_company.id)
  end

  def total_payments(chargeable, current_company)
    if chargeable.mediator_id.present? && chargeable.mediator_id == current_company.id
      chargeable.total_mediator_payments
    else
      chargeable.is_a?(Invoice) ? chargeable.total_customer_payments : chargeable.total_shipper_payments
    end
  end

  def balance_payable(chargeable, current_company)
    if chargeable.mediator_id.present? && chargeable.mediator_id == current_company.id
      chargeable.mediator_payments_balance
    else
      chargeable.is_a?(Invoice) ? chargeable.customer_payments_balance : chargeable.shipper_payments_balance
    end
  end

  def total_receipts(chargeable, current_company)
    if chargeable.mediator_id.present? && chargeable.mediator_id == current_company.id
      chargeable.total_mediator_receipts
    else
      chargeable.is_a?(Invoice) ? chargeable.total_vendor_receipts : chargeable.total_service_provider_receipts
    end
  end

  def balance_receivable(chargeable, current_company)
    if chargeable.mediator_id.present? && chargeable.mediator_id == current_company.id
      chargeable.mediator_receipts_balance
    else
      chargeable.is_a?(Invoice) ? chargeable.vendor_receipts_balance : chargeable.service_provider_receipts_balance
    end
  end

  def existing_payments(chargeable, current_company)
    payments = chargeable.payments.where(:payor_id => payor_id_for_payment(chargeable, current_company),
                              :payee_id => payee_id_for_payment(chargeable, current_company))
    payments += chargeable.transport_orders.map{|to| to.payments.select{|p| p}}.flatten if chargeable.is_a?(Invoice)
    return payments
  end

  def existing_receipts(chargeable, current_company)
    receipts = chargeable.payments.where(:payor_id => payor_id_for_receipt(chargeable, current_company),
                              :payee_id => payee_id_for_receipt(chargeable, current_company))
    receipts += chargeable.transport_orders.map{|to| to.payments.select{|p| p}}.flatten if chargeable.is_a?(Invoice)
    return receipts
  end

  def can_record_payments?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this any screen related to ledger
    return if chargeable.respond_to?(:invoice) && chargeable.invoice&.credit_ledger.present?

    if chargeable.is_a?(Invoice)
     chargeable.send(:vendor_payment?, current_company)
    else
      [chargeable.shipper_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

  def can_record_receipts?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this in any screen related to ledger
    return if chargeable.respond_to?(:invoice) && chargeable.invoice&.credit_ledger.present?

    if chargeable.is_a?(Invoice)
       chargeable.send(:customer_invoice?, current_company)
    else
      [chargeable.service_provider_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

  def payment_enabled?(chargeable)
    (chargeable.is_a?(Invoice) || chargeable.is_a?(TransportOrder) || chargeable.is_a?(Ledger)) && chargeable.payment_enabled?
  end

  def display_free_and_used_kms_if_available(charge_line_item)
    return unless charge_line_item.chargeable.is_a?(AttachedVehicleOrder)
    if charge_line_item.description.eql?(RatingRule::FREIGHT_CHARGE)
      free, used = charge_line_item.chargeable.free_and_used_kms
      if charge_line_item.chargeable.is_billing_montly_free_km_daily?
        safe_br + content_tag(:em, "(Free: #{'%.2f' % free}km / Daily )", class: 'small')
      else
        safe_br + content_tag(:em, "(Free: #{'%.2f' % free}km, Used: #{'%.2f' % used}km)", class: 'small')
      end
    elsif [TransportOrder::ADDITIONAL_KMS_CHARGE[:description], TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]].include?(charge_line_item.description)
      safe_br + content_tag(:em, charge_line_item.notes, class: 'small')
    end
  end

  def display_notes_for(charge_line_item)
    if charge_line_item.notes.present? && !(charge_line_item.chargeable.is_a?(AttachedVehicleOrder) && ([RatingRule::FREIGHT_CHARGE, TransportOrder::ADDITIONAL_KMS_CHARGE[:description], TransportOrder::ADDITIONAL_HOURS_CHARGE[:description]].include?(charge_line_item.description)))
      sanitized_notes = charge_line_item.notes.gsub("Ref#", "") if charge_line_item.notes.start_with?('Ref#')
      notes_arr = sanitized_notes.split("/") if sanitized_notes.present?
      notes = notes_arr.first+" " + notes_arr[2] if notes_arr.present? && ChargeLineItem::REFERENCABLE_TRANSPORT_ORDER_TYPES.include?(notes_arr.first)
      notes = charge_line_item.notes if notes.blank?
      safe_br + content_tag(:em, "(Notes: #{notes})", class: 'small')
    end
  end

  def display_transport_order_reference_if_available(charge_line_item)
    return safe_br + content_tag(:em, "", class: 'small') unless charge_line_item.notes.present? 
    if charge_line_item.notes.present? && charge_line_item.notes.start_with?("Ref#")
      display_notes_for(charge_line_item)
    else
      safe_br + content_tag(:em, "", class: 'small')
    end
  end


  def show_recompute_icon(chargeable)
    #if chargeable.try(:contract_id).present? || (chargeable.is_a?(TransportOrder) && chargeable.try(:market_vehicle?))
      link_to content_tag(:span, 'Recompute'), recompute_charges_path(chargeable_params(chargeable)), :confirm => 'Contract Based charges will appear. Do you want to continue?', :class => 'button', :id => :recompute_charges
    #end
  end

  def show_reallocate_cost_icon(chargeable)
    if chargeable.is_a?(AttachedVehicleOrder)
      link_to content_tag(:span, 'Re-Allocate Cost'), reallocate_costs_charges_path(chargeable_params(chargeable)), :confirm => 'Contract Based cost will allocate. Do you want to continue?', :class => 'button', :id => :reallocate_costs
    end
  end

  def show_cost_revenue_link(chargeable)
    link_to content_tag(:span, 'Cost/Revenue'), cost_contributers_list_path(:id => chargeable), :class => 'button'
  end

  def show_force_recompute_icon(chargeable)
    return unless permitted_to?(:force_recompute, :charges)
    return if chargeable.is_a?(TransportOrder) && chargeable.market_vehicle? && chargeable.contract_id.blank? && !chargeable.charges_manually_updated?
    delete_charge_params = chargeable_params(chargeable); delete_charge_params[:delete_charge] = true; delete_charge_params
    link_to content_tag(:span, 'Force Recompute'), recompute_charges_path(delete_charge_params), :confirm => 'This will delete old charges and create new. Do you want to continue?', :class => 'button', :id => :force_recompute_charges
  end

  def payment_entity_detail(chargeable)
    chargeable.respond_to?(:payment_entity_detail) ? chargeable&.payment_entity_detail : "#{chargeable&.class&.name}: #{chargeable&.number.presence || chargeable&.id}"
  end

  def add_dup_charge_link(form, charge_line_item, chargeable, other_charge)
    _obj = charge_line_item.dup
    _obj.assign_attributes(sequence_number: form.object.charge_line_items.map(&:sequence_number).max + 10, rating_rule_id: nil, unit_measure: ABSOLUTE, notes: nil)
    form.fields_for :charge_line_items, _obj do |c_form|
      link_to_function image_tag("plus_small.png", :alt => 'add new', :title => "Add New #{ChargeHelperMethods.display_description(c_form.object.description)}", :class => 'tipsy_tag', :id => "#{get_charge_id('add_new', c_form.object.description)}"), "$(this).closest('tr').next('tr').after('#{escape_javascript(render('charge', :c => c_form, :chargeable => chargeable, :other_charge => other_charge, :hide_units => true, :f => form))}');"
    end
  end

  def add_new_charge_link(form, chargeable, bottom = false)
    position = bottom ? 'before' : 'append'
    element = bottom ? "$('.transport_order').last()" : 'charge_line_item_table'
    form.fields_for :charge_line_items, form.object.charge_line_items.build, :child_index => 'NEW_RECORD' do |charge_line|
      link_to_function '+ add item', "#{element}.#{position}('#{escape_javascript(render(partial: '/charges/added_additional_charge', locals: { charge_line: charge_line, :chargeable => chargeable }))}');", id: 'add_item_button', :data => { :foo => render(partial: '/charges/added_additional_charge', locals: { charge_line: charge_line, :chargeable => chargeable})}
    end
  end

  def can_enter_charges(chargeable)
    return true if chargeable.try(:market_vehicle?)
    return false if chargeable.try(:requestable).is_a?(Manifest) && chargeable.requestable.requires_outsourced_delivery_lr? && !chargeable.dispatched?
    chargeable.try(:contract_id).present?
    return true if !chargeable.try(:requestable).is_a?(Manifest) && chargeable.try(:contract_id).present?
    return true if chargeable.try(:requestable).is_a?(Manifest) && !chargeable.requestable.requires_outsourced_delivery_lr? && chargeable.try(:contract_id).present?
  end

  def can_show_transport_order_dropdown(chargeable)
    return true if chargeable.is_a?(TripOrder)
    return true if chargeable.is_a?(TransportOrder) && (chargeable.is_a?(Challan) || chargeable.is_secondary) && chargeable.requestable_for_billing.present? && chargeable.requestable_for_billing.is_a?(Manifest)
    return true if chargeable.is_a?(AttachedVehicleOrder)
    false
  end

  def user_has_sell_or_buy_side_privilege(current_user, chargeable)
    if chargeable&.service_provider&.shipx_customer?
      current_user.has_privilege?(:can_mark_as_spot_procurement)
    else
      current_user.has_privilege?(:can_mark_as_market_vehicle)
    end
  end

end
