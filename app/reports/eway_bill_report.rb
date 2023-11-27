require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class EwayBillReport
  attr_accessor *EwayBillReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  LR_NUMBER                    = 'consignment_number'
  INVOICE_NUMBER               = 'invoice_number'
  INVOICE_DATE                 = 'invoice_date'
  INVOICE_VALUE                = 'invoice_value'
  EWAY_BILL_NUMBER             = 'eway_bill_number'
  EWAY_BILL_EXPIRY_DATE        = 'eway_bill_expiry_date'
  CONSOLIDATE_EWAY_BILL_NUMBER = 'consolidate_eway_bill_number'
  VEHICLE_NUMBER               = 'vehicle_number'
  DELIVERY_ORDER_NUMBER        = 'delivery_number'
  DISPATCH_DATE                = 'dispatch_date'
  READY_FOR_PICKUP_AT          = 'ready_for_pickup_at'
  SHIPPER_NAME                 = 'shipper_name'
  SHIPPER_CODE                 = 'shipper_code'
  TRANSPORTER                  = 'transporter'
  CONSIGNOR_COMPANY_NAME       = 'consignor_company_name'
  CONSIGNOR_COMPANY_CODE       = 'consignor_company_code'
  CONSIGNOR_FACILITY_CODE      = 'consignor_facility_code'
  CONSIGNEE_COMPANY_NAME       = 'consignee_company_name'
  CONSIGNEE_COMPANY_CODE       = 'consignee_company_code'
  CONSIGNEE_FACILITY_CODE      = 'consignee_facility_code'
  CONSIGNEE_FACILITY_NAME      = 'consignee_facility_name'
  SERVICE_OPTION               = 'service_option'
  CURRENT_ETA                  = 'current_eta'
  ORIGINAL_ETA                 = 'original_eta'
  WEIGHT                       = 'weight'
  PICKABLE_UNITS               = 'pickable_units'
  BILLABLE_WEIGHT              = 'billable_weight'
  WEIGHT_MEASURE               = 'weight_measure'
  YES                          = 'Yes'
  NO                           = 'No'
  ALL                          = 'All'
  DELIVERED                    = 'delivered'
  CANCELED                     = 'canceled'
  EWAY_BILL_STATUS             = 'eway_bill_status'

  DATE_ATTRIBUTES              = [INVOICE_DATE,EWAY_BILL_EXPIRY_DATE]

  SELECTED_ATTRIBUTES           = [LR_NUMBER, INVOICE_NUMBER, INVOICE_DATE, INVOICE_VALUE,WEIGHT,BILLABLE_WEIGHT,WEIGHT_MEASURE,DELIVERY_ORDER_NUMBER, EWAY_BILL_NUMBER, EWAY_BILL_EXPIRY_DATE,VEHICLE_NUMBER,SHIPPER_CODE,CONSOLIDATE_EWAY_BILL_NUMBER,EWAY_BILL_STATUS]

  ALL_ATTRIBUTES                = [LR_NUMBER, INVOICE_NUMBER, INVOICE_DATE, INVOICE_VALUE,WEIGHT,BILLABLE_WEIGHT,WEIGHT_MEASURE,DELIVERY_ORDER_NUMBER,TRANSPORTER,READY_FOR_PICKUP_AT, EWAY_BILL_NUMBER, EWAY_BILL_EXPIRY_DATE,VEHICLE_NUMBER,SHIPPER_NAME,SHIPPER_CODE,SERVICE_OPTION,CONSIGNOR_COMPANY_NAME,CONSIGNOR_COMPANY_CODE,CONSIGNOR_FACILITY_CODE,CONSIGNEE_COMPANY_NAME,CONSIGNEE_COMPANY_CODE,CONSIGNEE_FACILITY_CODE,PICKABLE_UNITS,CONSIGNEE_FACILITY_NAME,CURRENT_ETA,ORIGINAL_ETA,CONSOLIDATE_EWAY_BILL_NUMBER,EWAY_BILL_STATUS]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end
    selected_columns.select! { |x| x.strip.length > 0 }
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @start_date = @start_date.midnight
    @end_date   = @end_date.end_of_day
    @end_date_plus_one = @end_date_plus_one.midnight

    @user_location = user.facility
    @company = user.employed_by
    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report(@user_location)
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report(user_location)
    @record_array = []
    states = []
          states += [EwayApi::EWAY_NOT_REQ] if @not_required == 'true'
          states += [EwayApi::EWAY_REQ_VERIFICATION_PENDING] if @required_verification_pending == 'true'
          states += [EwayApi::EWAY_REQ_VALIDATION_ERROR] if @required_validation_error == 'true'
          states += [EwayApi::EWAY_REQ_VERIFIED] if @required_verified == 'true'

      lr_query = Lr.where("service_provider_id = (?) AND state not in (?)",@company.id,[DELIVERED,CANCELED])
      if @filter_type == READY_FOR_PICKUP_AT
        lr_query = lr_query.where("transport_orders.ready_for_pickup_at BETWEEN (?) AND (?) ",@start_date,@end_date_plus_one)
      else
        lr_query = lr_query.where("transport_orders.dispatch_date BETWEEN (?) AND (?) ",@start_date,@end_date_plus_one)
      end
      if @shipper_id.present?
        lr_query = lr_query.where(shipper_id: @shipper_id)
      end

      if @consignor_address_id.present?
        lr_query = lr_query.where("transport_orders.consignor_address_id = (?)", @consignor_address_id)
      end

      lr_query = lr_query.joins("LEFT JOIN transport_order_extensions ON transport_order_extensions.transport_order_id = transport_orders.id")
      lr_query = lr_query.where("transport_order_extensions.draft <> ? ",true)

      if states.present?
        lr_query = lr_query.eager_load(:consignment_invoice).where("consignment_invoices.eway_bill_status in (?)",states)
      else
        lr_query = lr_query.eager_load(:consignment_invoice)
      end

      if @invoice_number == NO
        lr_query = lr_query.where("transport_orders.invoice_number IS NULL OR transport_orders.invoice_number ='' OR consignment_invoices.invoice_number IS NULL OR consignment_invoices.invoice_number =''")
      elsif @invoice_number == YES
        lr_query = lr_query.where("consignment_invoices.invoice_number !='' AND transport_orders.invoice_number !=''")
      end

      if @eway_bill_number == NO
        lr_query = lr_query.where("transport_orders.invoice_number IS NULL OR transport_orders.invoice_number ='' OR consignment_invoices.eway_bill_number IS NULL OR consignment_invoices.eway_bill_number =''")
      elsif @eway_bill_number == YES
        lr_query = lr_query.where("consignment_invoices.eway_bill_number !='' AND transport_orders.invoice_number !=''
          ")
      end

      if @expiry_date.present?
        end_of_day = Time.zone.parse(@expiry_date.to_s)&.end_of_day
        lr_query = lr_query.where("consignment_invoices.eway_bill_expiry_date <= (?)", end_of_day) if end_of_day.present?
      end

      lrs = lr_query.group_by(&:id).values.flatten

      @my_logger.info "############ Consignment Invoices size: #{lrs.size}"

      @record_array = []
      lrs.map(&:master_lr).each do |lr|
        consignment_invoices = lr.try(:consignment_invoice).presence || [lr.try(:consignment_invoice).new]
        consignment_invoices.each do |ci|
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[LR_NUMBER] = lr.number
          record_obj[EWAY_BILL_STATUS] = ci.eway_status_humanized
          record_obj[INVOICE_NUMBER] = ci.invoice_number
          record_obj[INVOICE_DATE] = ci.invoice_date.try(:to_date)
          record_obj[DELIVERY_ORDER_NUMBER] = ci.delivery_order_number
          record_obj[INVOICE_VALUE] = ci.invoice_value
          record_obj[EWAY_BILL_NUMBER] = ci.eway_bill_number
          record_obj[EWAY_BILL_EXPIRY_DATE] = get_date(ci.eway_bill_expiry_date)
          record_obj[CONSOLIDATE_EWAY_BILL_NUMBER] = ci.consolidate_eway_bill_number
          record_obj[VEHICLE_NUMBER] = lr.notification_vehicle_number
          record_obj[WEIGHT] = ci.weight
          record_obj[BILLABLE_WEIGHT] = ci.volumetric_weight
          record_obj[WEIGHT_MEASURE] = ci.weight_measure.presence || lr.weight_measure
          record_obj[SHIPPER_CODE] = lr.shipper.try(:code)
          if @should_print_detailed_report
            record_obj[SHIPPER_NAME] = lr.shipper.try(:name)
            record_obj[PICKABLE_UNITS] = ci.pickable_units
            record_obj[READY_FOR_PICKUP_AT] = get_datetime(lr.ready_for_pickup_at)
            record_obj[CONSIGNOR_COMPANY_NAME] = lr.consignor_company.try(:name)
            record_obj[CONSIGNOR_COMPANY_CODE] = lr.consignor_company.try(:code)
            record_obj[CONSIGNOR_FACILITY_CODE] = lr.consignor_address.try(:code)
            record_obj[CONSIGNEE_COMPANY_NAME] = lr.consignee_company.try(:name)
            record_obj[CONSIGNEE_COMPANY_CODE] = lr.consignee_company.try(:code)
            record_obj[CONSIGNEE_FACILITY_CODE] = lr.consignee_address.try(:code)
            record_obj[CONSIGNEE_FACILITY_NAME] = lr.consignee_address.try(:name)
            record_obj[SERVICE_OPTION]         = lr.provided_service_option.try(:name)
            record_obj[TRANSPORTER] = lr.outsourced? ? lr.outsourced_service_provider_name : lr.try(:service_provider).try(:name)
            record_obj[CURRENT_ETA] = lr.current_eta
            record_obj[ORIGINAL_ETA] = lr.original_eta
          end

          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
        end
        sort_report(@record_array) unless @record_array.empty?
      end
    end


    def sort_type(attribute)
      case 
        when DATE_ATTRIBUTES.include?(attribute)    then :date
        else :string 
      end 
    end

    def generate_report # for html view
      @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
      #############
      return @record_array
    end

    def generate_header
      @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    end

end
