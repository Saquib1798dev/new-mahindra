class Uiapi::ChargesController < Uiapi::UiapisController
  #Done: Add another permission to have access to create/edit and view service order. And add before_action :only => [:method_name] {|c| c.authorize_filter(:privilege_name) }
  before_action :only => [:recompute, :get_additional_charge_types, :mark_foc, :reverse_foc, :update_charges_for_bill, :delete_charge_for_bill, :add_new_charge, :get_valid_uoms_for_charge_type] {|c| c.authorize_filter(privileges_based_on_chargeable)}
  before_action :only => [:recompute, :mark_foc, :reverse_foc, :get_foc_reason_codes, :update_charges_for_bill, :delete_charge_for_bill] {|c| c.authorize_filter(:manage_supplementary_service_orders) }
  before_action :get_chargeable, only: [:recompute, :mark_foc, :reverse_foc, :update_charges_for_bill, :delete_charge_for_bill, 
                                    :get_additional_charge_types, :get_valid_uoms_for_charge_type, :add_new_charge]
  
  def recompute
    if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
      Rails.logger.info("charges-controller---DeleteRecomputeChargesWorker---")
      DeleteRecomputeChargesWorker.perform_in(10.seconds, @chargeable.class.name, @chargeable.id)
      Rails.logger.info("charges-controller---delete_and_recompute_charges---")
    else
      @chargeable.send_later(:delete_and_recompute_charges)
    end
    respond_to do |format|
      format.json {render json: { response: { message: "Recomputation of charges make take some time. Please come back later." } } }
    end
  end
   def mark_foc
    reason_code = params[:foc_reason_code] if params[:foc_reason_code].present?
    reason_code = " " if reason_code.blank? || reason_code == ''
    respond_to do |format|
      if @chargeable.change_payment_mode!(Lr::FOC, reason_code, nil, current_user)
        sso = @chargeable&.supplementary_service_order if @chargeable.is_a?(SuppServiceOrderBill)
        if sso.present?
          sso.generate_supplementary_service_order_event!({event_type: Event::GENERAL, description: @chargeable&.number+" marked FOC: "+reason_code, event_location_facility_id: sso&.facility_id, reported_by: current_user&.name, occurred_at: DateTime.now})
          if sso.errors.present?
            format.json {render json: {exception:  sso.errors.full_messages }, status: :unprocessable_entity }
          else
           format.json {render json: {response: {message: "Bill submitted to be marked FOC. Recomputation of charges may take some time. Please come back later."} } }
          end
        end
      else
        format.json {render json: {exception: {message: "Unable to process this request!"}}, status: :unprocessable_entity}
      end
    end
  end
  def reverse_foc
    #TODO..reverse the foc here
    reason_code = ""
    reason_notes = ""
    respond_to do |format|
      if @chargeable.change_payment_mode!("to_bill", reason_code, reason_notes,current_user)
        sso = @chargeable&.supplementary_service_order if @chargeable.is_a?(SuppServiceOrderBill)
        if sso.present?
          sso.generate_supplementary_service_order_event!({event_type: Event::GENERAL, description: @chargeable&.number+" FOC reversed ", event_location_facility_id: sso&.facility_id, reported_by: current_user&.name, occurred_at: DateTime.now})
          if sso.errors.present?
            format.json {render json: {exception:  sso.errors.full_messages }, status: :unprocessable_entity }
          else
           format.json {render json: {response: {message: "Bill submitted to have FOC reversed. Recomputation of charges may take some time. Please come back later."} } }
          end
        end
      else
        format.json {render json: {exception: {message: "Unable to process this request!"}}, status: :unprocessable_entity}
      end
    end
  end

  def get_foc_reason_codes
    render json: {foc_reason_codes: SuppServiceOrderBill.foc_reason_codes(current_company&.id)} 
  end

  def get_additional_charge_types
    render json: {additional_charge_types: @chargeable&.additional_charge_types.present? ? @chargeable&.additional_charge_types.as_json : []}
  end

  def add_new_charge
    to_number = params[:recoverable_number]
    charge_line_item_attrs = params[:transport_order][:charge_line_items_attributes]
    to = nil
    respond_to do |format|
      begin
        to =  @chargeable.find_and_validate_recoverable(to_number) if params[:recovered_from_customer]&.to_s == "true"
        raise ShipxException.new("#{@chargeable&.class&.class_name} Invoice Already Submitted/closed", self) unless @chargeable&.edit_charge?
        raise ShipxException.new("Cannot edit charge", self) unless @chargeable&.recompute_charges?
        charge_types = charge_line_item_attrs.values.map{|a| a['description']} 
        invalid_charge_types = charge_types - to.additional_charge_types if params[:recovered_from_customer]&.to_s == "true"
        raise ShipxException.new("Charges #{invalid_charge_types.map{|ch| ch.humanize}&.join(',')} not valid for recoverable", self) if params[:recovered_from_customer]&.to_s == "true" && invalid_charge_types.present?
        TransportOrder.transaction do
           @chargeable.add_new_charge_line_item!(charge_line_item_attrs, to, current_user) 
           format.json {render json: @chargeable.as_json(include:{charge_line_items: { except: EXCLUDE_FIELDS_IN_API, methods: [:display_description, :is_penalty]  } }, only: [:id, :number, :payment_mode] , methods: [:contract_name, :edit_charge?, :recompute_charges?, :automatic_charge_computation_required?]), root: :bill}
        end
      rescue Exception => e
        @charge_line_items = @chargeable.charge_line_items.build(charge_line_item_attrs.values)
        _msg = e.message.present? ? "#{e.message}" : "Unable to add charges"
        
        format.json {render json: {exception: {message: _msg} }, status: :unprocessable_entity}
      end
    end
  end

  def get_valid_uoms_for_charge_type
    charge_type = params[:charge_type]
    _shipx_customer = @chargeable.shipx_customer if @chargeable.respond_to?(:shipx_customer)
    _defined_by = @chargeable.contract.try(:defined_by)
    list = RatingRule.valid_rating_uoms_for(charge_type, _shipx_customer, _defined_by).map { |u| [u.singularize, u] }

    if list.present?
      render json: {"data"=>list}
    else
      render json: {"data" =>[]}
    end
  end

  def update_charges_for_bill
    respond_to do |format|
      if @chargeable.present?
        #update the charges here
        _params_charge_attrs_minus_tax_lines = Hash.new 
        sso = @chargeable.supplementary_service_order if @chargeable.is_a?(SuppServiceOrderBill)
        params_charge_attrs =  params["bill"]["charge_line_items_attributes"]
        if sso.present? && sso.service_is_credit_or_debit_note
          params_charge_attrs.each{|k,v| _params_charge_attrs_minus_tax_lines[v["description"]] = v["unit_charge"] unless v["is_tax_line"]}   
        else
          params_charge_attrs.each{|k,v| params_charge_attrs[k] = v.select{|k1,v1| ChargeLineItem.attribute_names.include?(k1)}}
        end
        params["bill"]["charge_line_items_attributes"] = params_charge_attrs
        if sso.present? && sso.service_is_credit_or_debit_note && _params_charge_attrs_minus_tax_lines.present?
          if @chargeable.update_charges_credit_or_debit_note(_params_charge_attrs_minus_tax_lines)
            format.json {render json: @chargeable.as_json(include:{charge_line_items: { except: EXCLUDE_FIELDS_IN_API, methods: [:display_description, :is_penalty]  } }, only: [:id, :number, :payment_mode] , methods: [:contract_name, :edit_charge?, :recompute_charges?, :automatic_charge_computation_required?]), root: :bill}
          else
            format.json { render json: {exception: @chargeable&.errors.present? ? @chargeable&.errors&.full_messages&.join("\n").presence || "Unable to update charges." : "Unable to update charges."}, status: :unprocessable_entity}
          end
        else
          if params[:bill].present? && @chargeable.update_charges(params[:bill])
            format.json {render json: @chargeable.as_json(include:{charge_line_items: { except: EXCLUDE_FIELDS_IN_API, methods: [:display_description, :is_penalty]  } }, only: [:id, :number, :payment_mode] , methods: [:contract_name, :edit_charge?, :recompute_charges?, :automatic_charge_computation_required?]), root: :bill}
          else
            format.json { render json: {exception: @chargeable&.errors.present? ? @chargeable&.errors&.full_messages&.join("\n").presence || "Unable to update charges." : "Unable to update charges."}, status: :unprocessable_entity}
          end
        end
      else
        format.json {render json: {exception: {message: "Sorry, unable to process this request!"}}, status: :unprocessable_entity}
      end
    end
  end

  def delete_charge_for_bill
    if @chargeable.present?
      @charge = @chargeable.charge_line_items.find_by_id(params[:charge_line_id]) if @chargeable.present?
      if @charge.present?
        respond_to do |format|
          if @chargeable.is_a?(TransportOrder) && @chargeable.edit_charge? && @charge.destroy && @chargeable.recompute_tax!(@chargeable.reload.charge_line_items) && @chargeable.set_total_charge(@chargeable.reload.charge_line_items)
            format.json {render json: @chargeable.as_json(include:{charge_line_items: { except: EXCLUDE_FIELDS_IN_API, methods: [:display_description, :is_penalty] } }, only: [:id, :number, :payment_mode],  methods: [:contract_name, :edit_charge?, :recompute_charges?, :automatic_charge_computation_required?]), root: :bill}
          else
            format.json {render json:{exception: @charge.errors.full_messages.join("\n").presence || "Unable to delete"}, status: :unprocessable_entity }  
          end
        end
      else
        format.json {render json:{exception: {message: "Sorry, unable to process this request!"}}, status: :unprocessable_entity}
      end
    else
      format.json {render json: {exception: {message: "Sorry, unable to process this request!"}}, status: :unprocessable_entity}
    end
  end
 
  private

  def get_chargeable
    chargeable_type = params[:chargeable_type]
    unless CHARGEABLE_MODELS.include?(chargeable_type)
      respond_to do |format|
        format.json { render json: { exception: { message: "Unable to Process" } }, status: :unprocessable_entity }
      end
    else
      chargeable_id = params[:chargeable_id]
      # Note: using eval here, so be very careful..
      model = chargeable_type.camelize.constantize
      @chargeable = model.find(chargeable_id)
      unless @chargeable.present? && current_user.has_access?(@chargeable)
        respond_to do |format|
          logger.info("ACCESS_DENIED:Recompute_Charges:#{@chargeable.type}-#{@chargeable.id}")
          format.json { render json: { exception: { message: "Unable to Process" } }, status: :unprocessable_entity }
        end
      end
    end
  end


  def privileges_based_on_chargeable
    privileges = case get_chargeable
                  when Lr then [:edit_lr_charges, :edit_procurement_lr_charges]
                  when Challan then [:edit_challan_charges, :edit_procurement_challan_charges]
                  when SuppServiceOrderBill then [:edit_service_order_charges, :edit_procurement_service_order_charges]
                  when AttachedVehicleOrder then [:edit_vehicle_order_charges, :edit_procurement_vehicle_order_charges]
                  else [:edit_charges, :edit_procurement_charges]
                end
    privileges
  end

end

