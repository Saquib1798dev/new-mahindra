require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class FreightInvoiceReport
  attr_accessor *FreightInvoiceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns, :record_to_array, :record_lr_array

  INVOICE_NUMBER                = 'invoice_number'
  INVOICE_GROUP                 = 'invoice_group'
  INVOICE_DATE                  = 'invoice_date'
  DUE_DATE                      = 'due_date'
  INVOICE_STATUS                = 'invoice_status'
  SHIPPER_COMPANY_NAME          = 'shipper_company_name'
  CUSTOMER_COMPANY_NAME         = 'customer_company_name'
  VENDOR_COMPANY_NAME           = 'vendor_company_name'
  TOTAL_INVOICE_AMOUNT          = 'total_invoice_amount'
  TOTAL_TAXES                   = 'total_taxes'
  TOTAL_INCLUDE_TAXES           = 'total_charge'

  TRANSPORT_ORDER_NUMBER        = 'number'
  TRANSPORT_ORDER_TYPE          = 'type'
  COMPUTE_CHARGE                = 'compute_charge'
  CONSIGNOR_COMPANY_NAME        = 'consignor_company_name'
  CONSIGNOR_FACILITY_NAME       = 'consignor_facility_name'
  CONSIGNOR_ADDRESS             = 'consignor_address'
  CONSIGNOR_CITY                = 'consignor_city'
  CONSIGNOR_STATE               = 'consignor_state'
  CONSIGNEE_COMPANY_NAME        = 'consignee_company_name'
  CONSIGNEE_FACILITY_NAME       = 'consignee_facility_name'
  CONSIGNEE_ADDRESS             = 'consignee_address'
  CONSIGNEE_CITY                = 'consignee_city'
  CONSIGNEE_STATE               = 'consignee_state'
  DISPATCH_DATE                 = 'dispatch_date'
  DELIVERY_DATE                 = 'delivery_date'
  VEHICLE_NUMBER                = 'vehicle_number'
  TRUCK_TYPE                    = 'vehicle_type'
  ACTUAL_WEIGHT                 = 'actual_weight_in_kgs'
  BILLABLE_WEIGHT               = 'billable_weight_in_kgs'
  SPOT_VEHICLE                  = 'spot_vehicle'
  CUSTOMER_REF_NUMBER           = 'customer_ref_number' 
  PAYMENT                       = 'total_payment'
  BALANCE_PAYABLE               = 'balance_payable'
  TOTAL_CASH_PAYMENTS           = 'total_cash_payments'
  TOTAL_FUEL_CARD_PAYMENTS      = 'total_fuel_card_payments'
  PAYMENT_TERMS                 = 'payment_terms'
  PHYSICAL_COPY_SUBMITTED       = 'physical_copy_submitted_at'
  INVOICE_REF1                  = 'invoice_ref1'
  INVOICE_REF2                  = 'invoice_ref2'
  INVOICE_REF3                  = 'invoice_ref3'


  SUMMARY_ATTRIBUTES = [INVOICE_NUMBER, INVOICE_GROUP, INVOICE_DATE, DUE_DATE, INVOICE_STATUS, SHIPPER_COMPANY_NAME, CUSTOMER_COMPANY_NAME, CUSTOMER_REF_NUMBER, VENDOR_COMPANY_NAME, TOTAL_INVOICE_AMOUNT, TOTAL_TAXES, TOTAL_INCLUDE_TAXES, PAYMENT_TERMS, PHYSICAL_COPY_SUBMITTED, INVOICE_REF1, INVOICE_REF2, INVOICE_REF3]

  DETAIL_ATTRIBUTES =[INVOICE_NUMBER, INVOICE_GROUP, INVOICE_DATE, DUE_DATE, INVOICE_STATUS, CUSTOMER_REF_NUMBER, SHIPPER_COMPANY_NAME, CUSTOMER_COMPANY_NAME, VENDOR_COMPANY_NAME, PAYMENT_TERMS,
                      COMPUTE_CHARGE, CONSIGNOR_COMPANY_NAME, CONSIGNOR_FACILITY_NAME, CONSIGNOR_ADDRESS, CONSIGNOR_CITY, CONSIGNOR_STATE, CONSIGNEE_COMPANY_NAME, CONSIGNEE_FACILITY_NAME, 
                      CONSIGNEE_ADDRESS, CONSIGNEE_CITY, CONSIGNEE_STATE, DISPATCH_DATE, DELIVERY_DATE, VEHICLE_NUMBER, TRUCK_TYPE, TOTAL_INVOICE_AMOUNT, TOTAL_TAXES, TOTAL_INCLUDE_TAXES, 
                      ACTUAL_WEIGHT, BILLABLE_WEIGHT, TOTAL_CASH_PAYMENTS, TOTAL_FUEL_CARD_PAYMENTS, PAYMENT, BALANCE_PAYABLE, TRANSPORT_ORDER_NUMBER, TRANSPORT_ORDER_TYPE, PHYSICAL_COPY_SUBMITTED, INVOICE_REF1, INVOICE_REF2, INVOICE_REF3, SPOT_VEHICLE]

  BUY_SIDE_ATTRIBUTES = [TOTAL_CASH_PAYMENTS, TOTAL_FUEL_CARD_PAYMENTS, PAYMENT, BALANCE_PAYABLE]
  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = @selected_columns.unshift([TRANSPORT_ORDER_NUMBER, TRANSPORT_ORDER_TYPE]).flatten.uniq if (@selected_columns & [TRANSPORT_ORDER_NUMBER, TRANSPORT_ORDER_TYPE]).present?
    selected_columns = @selected_columns
    selected_columns.select! { |x| x.strip.length > 0 }
    @should_print_detailed_report = (selected_columns - (SUMMARY_ATTRIBUTES + BUY_SIDE_ATTRIBUTES)).present?
    @ordered_keys = @should_print_detailed_report ? DETAIL_ATTRIBUTES : (SUMMARY_ATTRIBUTES + BUY_SIDE_ATTRIBUTES)

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############


    @company = user.employed_by

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    

    @my_logger.info "REPORT Preparation complete"
    
  end

  def prepare_report
    @invoices = []

    status = []
    status += [Invoice::PREPARED] if @invoice_prepared == 'true'
    status += [Invoice::IN_PROGRESS] if @invoice_in_progress == 'true'
    status += [Invoice::SUBMITTED] if @invoice_submitted == 'true'
    status += [Invoice::CLOSED] if @invoice_closed == 'true'

    status_str = status.map { |state| "'#{state}'" }.join(', ')


    conditions = " status in (#{status_str}) AND invoice_date BETWEEN ? AND ?"

    if @date_type == "invoice_date"
      values = [@start_date, @end_date_plus_one]
    else
      values = [@start_date - 1.year, @end_date_plus_one]
    end

    if @report_type == FreightInvoiceReportForm::SELL_SIDE 
      if @shipper_id.present?
        conditions <<" AND shipper_id = ?"
        values << @shipper_id
      end
      conditions <<" AND vendor_id = ?"
      values << @company.id
    elsif @report_type == FreightInvoiceReportForm::BUY_SIDE 
      if @service_provider_id.present?
        conditions <<" AND vendor_id = ?"
        values << @service_provider_id
      end
      conditions <<" AND shipper_id = ?"
      values << @company.id
    end

    if @invoice_number.present?
      conditions <<" AND ( number = ? OR id = ? )"
      values << @invoice_number
      values << @invoice_number
    end

    if @invoice_group.present?
      conditions <<" AND invoice_group = ?"
      values << @invoice_group
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    invoices = Invoice.where(*cond_array)

    if @should_print_detailed_report == true
      relations_to_preload = [{:transport_orders => [:transport_order_extension, :consignor_address, :consignee_address, :provided_service_option, :vehicle, :truck_category,
                               :charge_line_items, :payments, :provided_service, {:secondary_transport_orders => [:provided_service, :service_provider]}]}, :invoice_charge_line_items]
    else
        relations_to_preload = [{:transport_orders => :payments}, :invoice_charge_line_items]
    end

    if @date_type == FreightInvoiceReportForm::PCS_DATE
      invoices = invoices.eager_load(:pcs_events).where(events: {occurred_at: @start_date..@end_date})
    elsif @pcs == FreightInvoiceReportForm::WITH_PCS
      invoices = invoices.eager_load(:pcs_events).where('events.eventable_id is not null')
    elsif @pcs == FreightInvoiceReportForm::WITHOUT_PCS
      invoices = invoices.eager_load(:pcs_events).where('events.eventable_id is null')
    elsif selected_columns.include?(PHYSICAL_COPY_SUBMITTED)
      invoices = invoices.preload(:pcs_events)
    end
    
    invoices = invoices.preload(relations_to_preload).all

    @record_array = []
    invoices.each do |i|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      @record_to_array = []

      invoice_number = i.number.present? ? i.number : i.id
      record_obj[INVOICE_NUMBER]              = invoice_number
      record_obj[INVOICE_GROUP]               = i.invoice_group
      record_obj[INVOICE_DATE]                = get_date(i.invoice_date)
      record_obj[DUE_DATE]                    = get_date(i.due_date)
      record_obj[INVOICE_STATUS]              = i.status.titleize
      record_obj[SHIPPER_COMPANY_NAME]        = i.shipper_name
      record_obj[CUSTOMER_COMPANY_NAME]       = i.customer_name
      record_obj[VENDOR_COMPANY_NAME]         = i.vendor_name
      record_obj[TOTAL_TAXES]                 = number_to_currency(i.service_tax)
      record_obj[TOTAL_INCLUDE_TAXES]         = number_to_currency(i.total_charge)
      record_obj[TOTAL_INVOICE_AMOUNT]        = number_to_currency(find_other_charge_by(record_obj[TOTAL_INCLUDE_TAXES], record_obj[TOTAL_TAXES]))
      record_obj[CUSTOMER_REF_NUMBER]         = i.customer_ref_number
      record_obj[PAYMENT_TERMS]               = i.payment_terms
      record_obj[PHYSICAL_COPY_SUBMITTED]     = get_date(i.pcs_events.try(:last).try(:occurred_at)) if selected_columns.include?(PHYSICAL_COPY_SUBMITTED)
      record_obj[INVOICE_REF1]                = i.invoice_ref1
      record_obj[INVOICE_REF2]                = i.invoice_ref2
      record_obj[INVOICE_REF3]                = i.invoice_ref3

      if @report_type == FreightInvoiceReportForm::BUY_SIDE && (selected_columns & FreightInvoiceReport::BUY_SIDE_ATTRIBUTES).present?
        record_obj[PAYMENT]                     = number_to_currency(i.total_advance_paid)
        record_obj[BALANCE_PAYABLE]             = number_to_currency(i.total_balance_payable)
        record_obj[TOTAL_CASH_PAYMENTS]         = number_to_currency(i.total_cash_payment_amount)
        record_obj[TOTAL_FUEL_CARD_PAYMENTS]    = number_to_currency(i.total_fuel_card_payment_amount)
      end
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)

      if @should_print_detailed_report == true
        @record_array.pop
        i.transport_orders.each do |to|
          @record_lr_array = []

          record_obj[TOTAL_TAXES]                   = number_to_currency(to.service_tax)
          record_obj[TOTAL_INCLUDE_TAXES]           = number_to_currency(to.total_charge)
          record_obj[TOTAL_INVOICE_AMOUNT]          = number_to_currency(find_other_charge_by(record_obj[TOTAL_INCLUDE_TAXES], record_obj[TOTAL_TAXES]))
          if @report_type == FreightInvoiceReportForm::BUY_SIDE  && (selected_columns & FreightInvoiceReport::BUY_SIDE_ATTRIBUTES).present?
            record_obj[PAYMENT]                     = number_to_currency(to.total_advance_paid)
            record_obj[BALANCE_PAYABLE]             = number_to_currency(to.total_balance_payable)
            record_obj[TOTAL_CASH_PAYMENTS]         = number_to_currency(to.payments.select{|pay| pay.payment_mode == "Cash"}.map(&:amount).sum)
            record_obj[TOTAL_FUEL_CARD_PAYMENTS]    = number_to_currency(to.payments.select{|pay| pay.payment_mode == "Fuel Card"}.map(&:amount).sum)
          end
            record_obj[TRANSPORT_ORDER_NUMBER]      = to.is_a?(TripOrder) ? to.try(:manifest).try(:number) : to.is_a?(AttachedVehicleOrder) ? to.transport_order_reference : to.try(:number)
            record_obj[TRANSPORT_ORDER_TYPE]        = to.type
            record_obj[COMPUTE_CHARGE]                = to.try(:transport_order_extension).try(:compute_charges)
          record_obj[CONSIGNOR_COMPANY_NAME]        = to.try(:consignor_company_name)
          record_obj[CONSIGNOR_FACILITY_NAME]       = to.is_a?(Lr) ? to.try(:consignor_facility_name) : ''
          record_obj[CONSIGNOR_ADDRESS]             = to.try(:consignor_address_text)
          record_obj[CONSIGNOR_CITY]                = to.consignor_city.present? ? to.consignor_city : to.try(:consignor_address).try(:city)
          record_obj[CONSIGNOR_STATE]               = to.consignor_state.present? ? to.consignor_state : to.try(:consignor_address).try(:state)
          record_obj[CONSIGNEE_COMPANY_NAME]        = to.try(:consignee_company_name)
          record_obj[CONSIGNEE_FACILITY_NAME]       = to.is_a?(Lr) ? to.try(:consignee_facility_name) : ''
          record_obj[CONSIGNEE_ADDRESS]             = to.try(:consignee_address_text)
          record_obj[ACTUAL_WEIGHT]                 = to.try(:weight_in_kgs).to_f.round(2)
          record_obj[BILLABLE_WEIGHT]               = to.try(:volumetric_weight_in_kgs).to_f.round(2)
          record_obj[SPOT_VEHICLE]                  = y_or_n(to.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)
          record_obj[CONSIGNEE_ADDRESS]             = to.try(:consignee_address_text)
          record_obj[CONSIGNEE_CITY]                = to.consignee_city.present? ? to.consignee_city : to.try(:consignee_address).try(:city)
          record_obj[CONSIGNEE_STATE]               = to.consignee_state.present? ? to.consignee_state : to.try(:consignee_address).try(:state)
          record_obj[DISPATCH_DATE]                 = get_datetime(to.dispatch_date)
          record_obj[DELIVERY_DATE]                 = get_datetime(to.delivered_at)
          record_obj[TRUCK_TYPE]                    = to.try(:attached_vehicle_id).present? ? AttachedVehicle.find_by_id(to.attached_vehicle_id).try(:vehicle).try(:truck_category).try(:name) : to.try(:truck_category).try(:name)
          record_obj[VEHICLE_NUMBER]                = to.is_a?(AttachedVehicleOrder) ? to.try(:attached_vehicle).try(:vehicle).try(:registration_number) : to.try(:vehicle).try(:registration_number)

          add_report_obj_for_selected_col_to_record_array(@record_to_array, record_obj, @sel_record_class, @selected_columns)

          if @summary_by == FreightInvoiceReportForm::DETAILS_INCLUDE_LRS && to.is_a?(TripOrder)

            to.lrs.each do |lr|

              record_obj[TOTAL_TAXES]                   = ''
              record_obj[TOTAL_INCLUDE_TAXES]           = ''
              record_obj[TOTAL_INVOICE_AMOUNT]          = ''
              record_obj[PAYMENT]                       = ''
              record_obj[BALANCE_PAYABLE]               = ''
              record_obj[TOTAL_CASH_PAYMENTS]           = ''
              record_obj[TOTAL_FUEL_CARD_PAYMENTS]      = ''
              record_obj[TRANSPORT_ORDER_NUMBER]        = lr.try(:number)
              record_obj[TRANSPORT_ORDER_TYPE]          = lr.type
              record_obj[COMPUTE_CHARGE]                = lr.try(:transport_order_extension).try(:compute_charges)
              record_obj[CONSIGNOR_COMPANY_NAME]        = lr.try(:consignor_company_name)
              record_obj[CONSIGNOR_FACILITY_NAME]       = lr.try(:consignor_facility_name)
              record_obj[CONSIGNOR_ADDRESS]             = lr.try(:consignor_address_text)
              record_obj[CONSIGNOR_CITY]                = lr.consignor_city.present? ? lr.consignor_city : lr.try(:consignor_address).try(:city)
              record_obj[CONSIGNOR_STATE]               = lr.consignor_state.present? ? lr.consignor_state : lr.try(:consignor_address).try(:state)
              record_obj[CONSIGNEE_COMPANY_NAME]        = lr.try(:consignee_company_name)
              record_obj[CONSIGNEE_FACILITY_NAME]       = lr.try(:consignee_facility_name)
              record_obj[CONSIGNEE_ADDRESS]             = lr.try(:consignee_address_text)
              record_obj[ACTUAL_WEIGHT]                 = lr.try(:weight_in_kgs).to_f.round(2)
              record_obj[SPOT_VEHICLE]                  = y_or_n(to.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)
              record_obj[BILLABLE_WEIGHT]               = lr.try(:volumetric_weight_in_kgs).to_f.round(2)
              record_obj[CONSIGNEE_CITY]                = lr.consignee_city.present? ? lr.consignee_city : lr.try(:consignee_address).try(:city)
              record_obj[CONSIGNEE_STATE]               = lr.consignee_state.present? ? lr.consignee_state : lr.try(:consignee_address).try(:state)
              record_obj[DISPATCH_DATE]                 = get_datetime(lr.dispatch_date)
              record_obj[DELIVERY_DATE]                 = get_datetime(lr.delivered_at)
              record_obj[TRUCK_TYPE]                    = lr.try(:attached_vehicle_id).present? ? AttachedVehicle.find_by_id(lr.attached_vehicle_id).try(:vehicle).try(:truck_category).try(:name) : lr.try(:truck_category).try(:name)
              record_obj[VEHICLE_NUMBER]                = lr.is_a?(AttachedVehicleOrder) ? lr.try(:attached_vehicle).try(:vehicle).try(:registration_number) : lr.try(:vehicle).try(:registration_number)

              add_report_obj_for_selected_col_to_record_array(@record_lr_array, record_obj, @sel_record_class, @selected_columns)
            end
            @record_to_array.push *@record_lr_array
          end
        end
        @record_array.push *@record_to_array
      end
    end

  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    return @record_array
  end

  def generate_header
    @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
  end

end
