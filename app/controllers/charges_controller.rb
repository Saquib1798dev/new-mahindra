class ChargesController < DesktopController
  before_action :only => [:update_chargeable_transport_order_extension]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :only => [:multi_edit, :multi_update] {|c| c.authorize_filter(privileges_based_on_chargeable)}
  before_action :only => [:multi_show] {|c| get_chargeable.is_prepaid_or_to_pay_lr? ? c.authorize_filter([:view_charges, :view_charges_for_prepaid_or_to_pay])
                                                                                                   : c.authorize_filter(:view_charges) }
  before_action :only => [:deactivate_advance_paid] {|c| c.authorize_filter([:manage_payments, :manage_receipts]) }
  before_action :only => [:cancel_paid_payment] {|c| c.authorize_filter([:can_cancel_paid_customer_receipts, :can_cancel_paid_vendor_payments])}
  # edit charges should be removed eventually. Adding this because it is required from record delivery
  before_action :only => [:update_advance_paid] {|c| c.authorize_filter([:manage_payments, :manage_receipts, :record_payments, :record_receipts] + privileges_based_on_chargeable ) }
  before_action :only => [:mark_paid, :mark_as_paid,:edit_advance_paid_entry, :update_advance_paid_entry] {|c| c.authorize_filter([:manage_payments, :manage_receipts, :record_payments, :record_receipts]) }

  before_action :set_menu_to_bookings, :only => [:multi_edit, :multi_update, :recompute]
  before_action :set_menu_to_invoices, :only => [:multi_show]
  before_action :get_chargeable, :except =>[:get_payment_mode_info, :get_appropriate_vendor_list, :show_rule_on_charge]
  before_action :get_payment, :only => [:show_advance_paid_entry, :mark_as_paid ,:edit_advance_paid_entry, :update_advance_paid_entry, :mark_paid, :deactivate_advance_paid, :delete_advance_paid, :print_advance_paid, :refresh_pg_payment, :cancel_paid_payment]
  before_action :validate_advance_payable_enabled, :only => [:show_advance_paid, :update_advance_paid, :delete_advance_paid, :advance_paid_entry_form, :deactivate_advance_paid, :show_advance_paid_entry]
  before_action :prepare_payment_form, :only=> [:show_advance_paid, :mark_as_paid, :advance_paid_entry_form, :edit_advance_paid_entry, :multi_show]

  #filter_access_to [:multi_edit, :multi_update, :multi_show]

  def show_advance_paid
  end

  def multi_edit
    @charges = @chargeable.return_or_build_charge_line_items
    @messages = @chargeable.all_charge_messages_for(current_company)
  end

  def show_rule_on_charge
    @charge_line_item = ChargeLineItem.find_by_id(params["charge_line_item_id"])
    @rating_rule = @charge_line_item.rating_rule
    render_facebox_block
  end

  def multi_update
    if params[:transport_order].present? && @chargeable.update_charges(params[:transport_order], current_user)
      redirect_to params[:return_url].present? ? params[:return_url] : chargeable_path
    else
      flash[:error] = "Error while updating the charges. Please try again"
      @charges = @chargeable.return_or_build_charge_line_items
      render :action => 'multi_edit'
    end
  end

  def destroy
    @charge = @chargeable.charge_line_items.find_by_id(params[:id])
    respond_to do |format|
      if @chargeable.is_a?(TransportOrder) && @chargeable.edit_charge? && @charge.destroy && @chargeable.set_total_charge(@chargeable.reload.charge_line_items)
        format.html { redirect_to multi_edit_charges_path(chargeable_params(@chargeable)) }
        format.js
      else
        flash[:error] = @charge.errors.full_messages.join("\n").presence || "Unable to delete"
        format.html { redirect_to multi_edit_charges_path(chargeable_params(@chargeable)) }
        format.js { js_redirect_to(multi_edit_charges_path(chargeable_params(@chargeable))) }
      end
    end
  end

  def advance_paid_entry_form
    render_facebox_block
  end

  def change_billing_level_form
     render_facebox_block
  end

  def change_billing_level
    manifest = @chargeable.requestable if @chargeable.requestable.is_a?(Manifest)
    if manifest.present? && manifest.change_billing(params["manifest"])
      flash[:notice] = "Billing level changed successfully."
    else
      flash[:error] = "Unable to change billing level."
    end
    redirect_to request.referer
  end

  def deactivate_advance_paid
    @item = @payment 
    respond_to do |format|
      if @item.present? && @item.status == Payment::STATUS_PAID
        flash[:error] = "Paid Payments cannot be canceled"
        format.html {redirect_to request.referer }
        format.js {js_redirect_to request.referer}
      elsif @item.present? && @item.cancel
        format.html do 
          flash[:notice] = "Payment was successfully canceled"
          redirect_to request.referer 
        end
        format.js 
      else 
        flash[:error] = "Failed to cancel payment"
        format.html {redirect_to request.referer }
        format.js {js_redirect_to request.referer}
      end
    end
  end

  def cancel_paid_payment
    respond_to do |format|
      if @payment.present? && @payment.cancel_paid_payment
        format.html do
          flash[:notice] = "Payment was successfully canceled"
          redirect_to request.referer
        end
        format.js
      else
        flash[:error] = "Failed to cancel payment"
        format.html {redirect_to request.referer }
        format.js {js_redirect_to request.referer}
      end
    end
  end

  def show_advance_paid_entry
    @chargeable_charges_summary_array = @chargeable&.charges_summary_array(current_company) if @chargeable.respond_to?(:charges_summary_array)
    if @payment.present?
      @audits = @payment.audits.descending.paginate :page => params[:page], :per_page => 15
      @return_url = request.referer
      render
    else 
      flash[:error]= "Payment not found"
      redirect_to request.referer
    end
  end

  def refresh_pg_payment
    if @payment.present?
      @payment.check_pg_status
    else
      flash[:error] = "Payment not found"
    end
    redirect_to request.referer
  end

  def edit_advance_paid_entry
    @return_url = request.referer
    if @payment.present? && @payment.payment_mode != Payment::PAYMENT_GATEWAY
      render
    else 
      flash[:error]="Payment not found"
      redirect_to request.referer
    end
  end

  def update_advance_paid_entry
    shipx_customer = @chargeable.respond_to?(:shipx_customer) ? @chargeable.shipx_customer : current_company.try(:shipx_customer)
    params["payment"]["tds_percentage_cc_id"] = CategoryCode.get_id_for("TDSPercentage", shipx_customer, params["payment"]["tds_percentage"]) if params["payment"]["tds_percentage"].present?
    params[:payment][:amount] = params[:payment][:amount].to_f.round(2)   
    if attr_params["payments"].present? && attr_params["payments"]["tds_percentage"].blank?
      attr_params["payments"]["tds_percentage"] = 0.00
    end

    if @payment.present?
      if @payment.update_payment_attrs(params)
        flash[:notice] = "Successfully updated payment"
        ## Need to think this better. Chargeable path is worst place to take in this. Intelligently decide if we should take to payment dashboards or chargeable based on what permission user has. Also return url is not safe security wise -nitin
        redirect_to params[:return_url].presence || chargeable_path
      else 
        flash[:error] = @payment&.errors.present? ?  @payment&.errors.full_messages&.join(",") :  "Failed to update payment"
        prepare_payment_form
        render action: 'edit_advance_paid_entry'
      end
    else 
      flash[:error]="Payment not found"
      redirect_to request.referer
    end
  end

  def additional_charge
    render_facebox_block
  end

  def add_new_charge
    to_number = params[:consignment_number]
    charge_line_item_attrs = params[:transport_order][:charge_line_items_attributes]
    to = nil
    begin
      to =  @chargeable.find_and_validate_recoverable(to_number) if params[:recovered_from_customer] == "true"
      raise ShipxException.new("Challan Invoice Already Submitted/closed", self) unless @chargeable&.edit_charge?
      raise ShipxException.new("Cannot edit charge", self) unless @chargeable&.recompute_charges?

      charge_types = charge_line_item_attrs.values.map{|a| a['description']} 
      invalid_charge_types = charge_types - to.additional_charge_types if params[:recovered_from_customer] == "true"
      raise ShipxException.new("Charges #{invalid_charge_types.join(',')} not valid for recoverable", self) if params[:recovered_from_customer] == "true" && invalid_charge_types.present?

      Challan.transaction do
         @chargeable.add_new_charge_line_item!(charge_line_item_attrs, to, current_user)
         flash[:notice] = "Charges added successfully"
         redirect_to procurement_challan_path(@chargeable&.response_id, @chargeable)
      end
    rescue Exception => e
      @charge_line_items = @chargeable.charge_line_items.build(charge_line_item_attrs.values)
      _msg = e.message.present? ? "#{e.message}" : "Unable to add charges"
      flash[:error] = _msg
      render action: 'additional_charge'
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
      render json: false
    end
  end

  def mark_as_paid
    render_facebox_block
  end

  def mark_paid 
    @payment.update_payment_attrs(params)
    @item = @payment
    respond_to do |format|
      if @item.present? && @item.mark_paid
        format.html do
          flash[:notice] = "Payment was successfully marked paid"
          redirect_to request.referer 
        end
        format.js 
      else 
        flash[:error] = @item&.errors.present? ? @item&.errors.full_messages&.join(",") : "Failed to change payment status"
        format.html {redirect_to request.referer }
        format.js {js_redirect_to request.referer}
      end
    end
  end

  def update_advance_paid
    attr_params = [:lr, :challan, :invoice, :attached_vehicle_order, :trip_order, :vehicle_order, :ledger].map{|par| params[par].presence}.compact.uniq.first
    shipx_customer = @chargeable.respond_to?(:shipx_customer) ? @chargeable.shipx_customer : current_company.try(:shipx_customer)
    attr_params["payments"]["tds_percentage_cc_id"] = CategoryCode.get_id_for("TDSPercentage", shipx_customer, attr_params["payments"]["tds_percentage"])
    attr_params[:payments][:amount] =  attr_params[:payments][:amount].to_f.round(2) 
    payment_id = @chargeable.update_payments(attr_params)
    payment = Payment.find(payment_id) if payment_id.present?
    if payment.present? && payment.payment_mode == Payment::PAYMENT_GATEWAY && payment.active?
      flash[:notice] = "Successfully initiated the payment"
      redirect_to show_advance_paid_entry_charges_path(chargeable_params(@chargeable).merge(:advance_paid_line_item_id => payment_id))
    elsif payment.present?
      flash[:notice] = "Successfully added advance paid entry"
      redirect_to params[:return_url].presence || chargeable_path
    else
      flash[:error] =  @chargeable&.errors.present? ? @chargeable&.errors.full_messages&.join(",") : "Could not add advance payment, please try again"
      prepare_payment_form
      if @chargeable.is_a?(Ledger)
        redirect_to passbook_ledger_url(id: @chargeable.id)
      else
        redirect_to  params[:return_url]
      end
    end
  end

  def edit_tan_no
    render_facebox_block
  end

  def update_tan_no
    if params[:tan_no].present?
      if @chargeable.is_a?(Invoice)
        customer = @chargeable.customer.primary_facility.update_attributes!(tan_no: params[:tan_no])

        flash[:notice] = "Successfully updated TAN# for customer"
        redirect_to show_advance_paid_charges_path(chargeable_params(@chargeable).merge(:type => "customer"))
      elsif @chargeable.is_a?(TransportOrder)
        customer = @chargeable.invoice_customer.primary_facility.update_attributes!(tan_no: params[:tan_no])

        flash[:notice] = "Successfully updated TAN# for customer"
        redirect_to show_advance_paid_charges_path(chargeable_params(@chargeable))
      end
    end
  end

  
  # This should not be required. We should remove this once confirmed
  def delete_advance_paid
    # NOTE It is important to use find here, and not use advance_paid_line_items because activerecord caches stale state which is incorrect (used in view)
    # nitin- find is happening in get_payment. So, above comment is still fine.
    @item = @payment
    respond_to do |format|
      if @item.present? && @item.destroy
        format.html { redirect_to multi_edit_charges_path(chargeable_params(@chargeable)) }
        format.js
      else
        flash[:error] = "Failed to delete advance line item."
        format.html { redirect_to multi_edit_charges_path(chargeable_params(@chargeable)) }
        format.js { js_redirect_to multi_edit_charges_path(chargeable_params(@chargeable)) }
      end
    end
  end

  def recompute
    if params[:delete_charge].present?
      if SidekiqWorker.is_worker_active?(DeleteRecomputeChargesWorker)
        Rails.logger.info("charges-controller---DeleteRecomputeChargesWorker---")
        DeleteRecomputeChargesWorker.perform_in(10.seconds, @chargeable.class.name, @chargeable.id)
        Rails.logger.info("charges-controller---delete_and_recompute_charges---")
      else
        @chargeable.send_later(:delete_and_recompute_charges)
      end
      #test case 1 
    else
      if SidekiqWorker.is_worker_active?(ComputeRateAndSaveWorker)
        Rails.logger.info("charges-controller---ComputeRateAndSaveWorker---")
        ComputeRateAndSaveWorker.perform_in(30.seconds,@chargeable.class.name, @chargeable.id)
        Rails.logger.info("charges-controller---delayed-job---")
      else
        @chargeable.send_later(:compute_rate_and_save)
      end
      #test case 1

      #sidekiq
      # Assuming @chargeable is an object of any type (e.g., Chargeable)
    end
    flash[:notice] = "Recomputation of charges may take some time, please comeback later."
    redirect_to params[:return_url].present? ? params[:return_url] : chargeable_path
  end

  def multi_show
    @messages = @chargeable.all_charge_messages_for(current_company)
  end

  def update_chargeable_transport_order_extension
    if @chargeable.update_chargeable_transport_order_extension_market_vehicle(params[:transport_order_extension])
      notice = @chargeable.try(:market_vehicle?).present? ? "Successfully updated" : "Recomputation of charges may take some time, please comeback later."
      flash[:notice] = notice
      render json: { success: notice }.as_json
    else
      error_msg = @chargeable.errors.first.try(:last) || "Unable to update."
      flash[:error] = error_msg
      render json: { error: error_msg }.as_json
    end
  end

  def get_details_of_transport_orders
    to_id = params[:to_id].to_i if params[:to_id].present?
    if to_id.present? && @chargeable.present?
      case
      when @chargeable.is_a?(TripOrder)
        to = @chargeable&.lrs.detect{|lr| lr&.id == to_id}
      when (@chargeable.is_a?(Challan) || @chargeable.is_secondary) && @chargeable.requestable_for_billing.present? && @chargeable.requestable_for_billing.is_a?(Manifest)
        to =  @chargeable&.requestable_for_billing&.lrs.detect{|lr| lr&.id == to_id}
      when @chargeable.is_a?(AttachedVehicleOrder)
        to = @chargeable&.all_tos_part_of_avo.detect{|lr| lr.id == to_id}
      else
        to = nil
      end
    end
    if to.present?
      return_hash = {:type =>to&.respond_to?(:type) ? to&.type : to&.class&.name, :id=> to&.id, :number=>to&.number.presence || to&.transport_order_reference} 
      render json: { to: return_hash}.to_json
    else
      render json: {"to": {}}.to_json
    end
  end

  def print_advance_paid
    if @payment.present?
      print_template_name = @payment.print_template(current_company)
      render_print(print_template_name, @payment.print_xml, [@payment.service_provider.try(:id)].compact)
    else 
      flash[:error]= "Payment not found"
      redirect_to request.referer
    end 
  end

  def reallocate_costs
    #@chargeable.send_later(:reallocate_costs)
    AttachedVehicleOrder.create_or_destroy_cost_revenue(@chargeable)
    flash[:notice] = "Reallocation of costs may take some time, please comeback later."
    redirect_to chargeable_path
  end

  def get_payment_mode_info
    cc = CategoryCode.find_by_id(params[:category_id])
    if cc.present?
      render json: {system_payment_mode: cc.reference_1, payment_mode: cc.name, associated_to_service: cc.reference_3 }
    else
      render json: false
    end
  end

  def get_appropriate_vendor_list
    respond_to do |format|
      format.js
    end
  end

  protected

  # TODO Fix security bug
  def get_chargeable
    chargeable_type = params[:chargeable_type]
    unless CHARGEABLE_MODELS.include?(chargeable_type)
      flash[:error] = "Sorry, it's not a valid url."
      redirect_back_or_default('/') 
    else
      chargeable_id = params[:chargeable_id]
      # Note: using eval here, so be very careful..
      model = eval chargeable_type.camelize
      @chargeable = model.find(chargeable_id)
      unless @chargeable.present? && current_user.has_access?(@chargeable)
        flash[:error] = "Sorry, you are not allowed to access that page."
        redirect_to request.referer
      end
      @chargeable
    end
  end

  def get_payment
    @advance_paid_line_item_id = params[:advance_paid_line_item_id]
    @payment = @chargeable.payments.find_by_id(@advance_paid_line_item_id)
    if !@payment.present? && @chargeable.is_a?(Invoice)
      all_payments=@chargeable&.transport_orders.eager_load(:payments).where(payments: {id:@advance_paid_line_item_id}).collect{|to| to.payments}.flatten
      @payment = all_payments.first  if all_payments.present? #since we already have payment id in where clause it is only possible to have one correct payment in all_payments
    end
  end

  def chargeable_path(invoice_type = nil)
    if @chargeable.is_a?(Lr) && (@chargeable.is_secondary == false || @chargeable.service_provider_id == current_company.id)
      consignment_path(@chargeable.id)
    elsif @chargeable.is_a?(QuoteServiceProviderResponse)
      quote_response_path(@chargeable.request, @chargeable)
    elsif @chargeable.is_a?(AttachedVehicleOrder)
      type = @chargeable.service_provider_id == current_company.id ? 'provided' : 'leased'
      attached_vehicles_path(type: type)
    elsif @chargeable.is_a?(TripOrder)
      manifest_path(@chargeable.manifest)
    elsif @chargeable.is_a?(Invoice)
      invoice_path(@chargeable, type: invoice_type)
    elsif @chargeable.is_a?(Ledger)
      passbook_ledger_path(id: @chargeable.id, entity_type: params[:entity_type])
    else
      procurement_challan_path(@chargeable.response_id, @chargeable.id)
    end
  end
  helper_method :chargeable_path

  def validate_advance_payable_enabled
    unless (@chargeable.is_a?(Invoice) || @chargeable.is_a?(TransportOrder) || @chargeable.is_a?(Ledger) ) && @chargeable.payment_enabled?
      flash[:error] = "Advance can't be recorded against this entity"
      case @chargeable
        when TransportOrder then redirect_to multi_edit_charges_path(chargeable_params(@chargeable))
        when Invoice then  redirect_to chargeable_path
      end
    end
  end

  def prepare_payment_form
    @payee_payment_accounts = @chargeable.payee_payment_accounts(current_user)
    @payor_payment_accounts = @chargeable.payor_payment_accounts(current_user)
    unless @chargeable.is_a?(Ledger) # Wallet cannot be recharged by another wallet now. If it changes, fix it.
      ledger_arr = @chargeable.ledgers(current_company)
      @ledgers = ledger_arr.present? ? ledger_arr&.map{|l| [l[0], l[1] ]} : []
      @ledger_balance_json = ledger_arr.present? ? ledger_arr&.map{|l| [l[1], l[2].to_f]}&.to_h&.to_json : []
    end
    applicable_to    = get_payment_mode_types_applicable_for(@chargeable, current_company)
    @payment_tids = current_user.primary_facility&.payment_tids
    @payment_modes   = Payment.list_of_payment_mode_types_based_on_ref(CategoryCode::PAYMENT_MODE_TYPE, current_company.id, applicable_to, @chargeable.is_a?(Ledger),false, @payment_tids.present?)
    @payment_mode_id = CategoryCode.where(name: @payment.payment_mode, reference_1: @payment.system_payment_mode).last&.id if @payment.present?
    @chargeable_charges_summary_array = @chargeable.charges_summary_array(current_company) if @chargeable.respond_to?(:charges_summary_array)
    @default_tds_percentage = get_vendor_of_chargeable&.default_tds_percentage.presence || (@chargeable.respond_to?(:provided_service) ? @chargeable&.provided_service&.default_tds_percentage : nil)  if is_payment?(@chargeable, current_company)
    # Don't give option if they can't use it.
    #@payment_modes -= ["NEFT"] unless @payee_payment_accounts.present? # Revisit this when we have other kind of payment accounts apart from NEFT. Need to make automatically find it then. 
    #@payment_modes -= ["Wallet"] unless !@chargeable.is_a?(Ledger) &&  @ledgers.present? #Revisit this when we have different kind of ledgers. We should have payment modes based on ledger type present.
    #@payment_modes -= ["Wallet"] if @chargeable.is_a?(Ledger)  #Revisit this when we have different kind of ledgers. We should have payment modes based on ledger type present.
  end

  def get_vendor_of_chargeable
    return @chargeable.service_provider if @chargeable.respond_to?(:service_provider)
    return @chargeable.vendor if @chargeable.is_a?(Invoice)
  end

  def get_payment_mode_types_applicable_for(chargeable, current_company)
    return "Receipt"  if is_receipts?(@chargeable, current_company)
    return "Payment"  if is_payment?(@chargeable, current_company) && !is_receipts?(@chargeable, current_company)
  end

  def is_payment?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this any screen related to ledger
    if chargeable.is_a?(Invoice)
     chargeable.send(:vendor_payment?, current_company)
    else
      [chargeable.shipper_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

  def is_receipts?(chargeable, current_company)
    return if chargeable.is_a?(Ledger) # Not using this in any screen related to ledger
    if chargeable.is_a?(Invoice)
       chargeable.send(:customer_invoice?, current_company)
    else
      [chargeable.service_provider_id, chargeable.mediator_id].include?(current_company.id)
    end
  end

  def privileges_based_on_chargeable
    chargeable = get_chargeable
    privileges = case chargeable
                  when Lr then [:edit_procurement_lr_charges, :edit_lr_charges]
                  when Challan then [:edit_procurement_challan_charges, :edit_challan_charges]
                  when TripOrder then [:edit_trip_charges]
                  when SuppServiceOrderBill then [:edit_procurement_service_order_charges, :edit_service_order_charges]
                  when AttachedVehicleOrder then [:edit_procurement_vehicle_order_charges, :edit_vehicle_order_charges]
                  else [:edit_procurement_charges, :edit_charges]
                end
    privileges += [:edit_charges_for_prepaid_or_to_pay] if chargeable.respond_to?(:is_prepaid_or_to_pay_lr?) && chargeable.is_prepaid_or_to_pay_lr? 
    privileges
  end

end
