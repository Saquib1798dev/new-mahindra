require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ProcEfficiencyReport
  include AdditionalCharges
  attr_accessor *ProcEfficiencyReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  TYPE                        = 'type'
  NUMBER                      = 'number'
  SERVICE                     = 'service_name'
  DISPATCH_DATE               = 'dispatch_date'
  DELIVERY_DATE               = 'deliver_date'
  DELIVERY_RECORDED_DATE      = 'delivery_recorded_date'
  SERVICE_START_DATE          = 'service_start_date'
  SERVICE_COMPLETED_DATE      = 'service_completed_date'
  VEHICLE_TYPE                = 'vehicle_type'
  VEHICLE_NUMBER              = 'vehicle_number'
  ACTUAL_WEIGHT               = 'actual_weight'
  ACTUAL_WEIGHT_UOM           = 'actual_weight_uom'
  BILLABLE_WEIGHT             = 'billable_weight'
  BILLABLE_WEIGHT_UOM         = 'billable_weight_uom'
  VOLUME                      = 'volume'
  VOLUME_MEASURE              = 'volume_uom'
  SHIPPER_NAME                = 'shipper_name'
  ORIGINAL_SHIPPER_NAME       = 'original_shipper_name'
  PICKUP_BRANCH               = 'pickup_branch'
  DELIVERY_BRANCH             = 'delivery_branch'
  ORIGIN_STATE                = 'origin_state'
  DESTINATION_STATE           = 'destination_state'
  CONSIGNOR_NAME              = 'consignor_name'
  CONSIGNEE_NAME              = 'consignee_name'
  CONSIGNOR_CITY              = 'consignor_city'
  CONSIGNEE_CITY              = 'consignee_city'
  CONSIGNOR_COMPANY           = 'consignor_company_name'
  CONSIGNEE_COMPANY           = 'consignee_company_name'
  CONSIGNOR_PIN               = 'consignor_pin'
  CONSIGNEE_PIN               = 'consignee_pin'
  TOTAL_PACKAGE_QUANTITY      = 'total_packages'
  CONSIGNOR_INVOICE_NO        = 'invoice_no/reference_no'
  TRANSACTION_DATE            = 'transaction_date'


  TOTAL_SELL_CHARGE           = 'total_sell_price'
  ORIGINAL_SELL_CHARGE        = 'original_sell_price'
  TOTAL_BUY_CHARGE            = 'total_buy_price'
  PICKUP_CHARGE               = 'buy_price_pickup'
  LINE_HAUL_CHARGE            = 'buy_price_line_haul'
  DELIVERY_CHARGE             = 'buy_price_delivery'
  FEEDER_CHARGE               = 'buy_feeder_charge'
  SO_BUY_CHARGE               = 'buy_price_services'
  GAIN_ON_TOTAL_CHARGE        = 'gain_on_total'
  GAIN_PERCENTAGE             = 'gain_percentage'
  LOSS_ON_TOTAL_CHARGE        = 'loss_on_total'
  LOSS_PERCENTAGE             = 'loss_percentage'
  DIFFERENCE_ON_TOTAL_CHARGE  = 'difference_on_total'
  DIFFERENCE_PERCENTAGE       = 'difference_percentage'

  PICKUP_FREIGHT_CHARGE       = 'pickup_freight_charge'
  PICKUP_OTHER_CHARGE         = 'pickup_other_charge'
  PICKUP_TOTAL_CHARGE         = 'pickup_total_charge'
  PICKUP_ACTUAL_SP            = 'pickup_actual_service_provider'
  PICKUP_PROCURED_FOR         = 'pickup_procured_for'

  LINE_HAUL_FREIGHT_CHARGE    = 'line_haul_freight_charge'
  LINE_HAUL_ADD_KMS_CHARGE    = 'line_haul_additional_kms_charge'
  LINE_HAUL_HANDLING_CHARGE   = 'line_haul_handling_charge'
  LINE_HAUL_OTHER_CHARGE      = 'line_haul_other_charge'
  LINE_HAUL_TOTAL_CHARGE      = 'line_haul_total_charge'
  LINE_HAUL_ACTUAL_SP         = 'line_haul_actual_service_provider'
  LINE_HAUL_PROCURED_FOR      = 'line_haul_procured_for'

  DELIVERY_FREIGHT_CHARGE     = 'delivery_freight_charge'
  DELIVERY_ODA_CHARGE         = 'delivery_oda_charge'
  DELIVERY_OTHER_CHARGE       = 'delivery_other_charge'
  DELIVERY_TOTAL_CHARGE       = 'delivery_total_charge'
  DELIVERY_ACTUAL_SP          = 'delivery_actual_service_provider'
  DELIVERY_PROCURED_FOR       = 'delivery_procured_for'
  CONSIGNEE_FACILITY_CODE     = 'consignee_facility_code'
  INVOICE_VALUE               = 'invoice_value'
  TRIP_LR_NUMBERS             = 'trip_lr_numbers'

  FEEDER_FREIGHT_CHARGE       = 'feeder_freight_charge'
  FEEDER_ADD_KMS_CHARGE       = 'feeder_additional_kms_charge'
  FEEDER_HANDLING_CHARGE      = 'feeder_handling_charge'
  FEEDER_OTHER_CHARGE         = 'feeder_other_charge'
  FEEDER_TOTAL_CHARGE         = 'feeder_total_charge'
  FEEDER_ACTUAL_SP            = 'feeder_actual_service_provider'
  FEEDER_PROCURED_FOR         = 'feeder_procured_for'

  CUSTOMER_INVOICE_DATE       = 'customer_invoice_date'
  CUSTOMER_INVOICE_STATUS     = 'customer_invoice_status'
  CUSTOMER_BA_INVOICE_NUMBER  = 'customer_ba_invoice_number'

  PICKUP_INVOICE_NUMBER       = 'pickup_invoice_number'
  LINE_HAUL_INVOICE_NUMBER    = 'line_haul_invoice_number'
  DELIVERY_INVOICE_NUMBER     = 'delivery_invoice_number'
  FEEDER_INVOICE_NUMBER       = 'feeder_invoice_number'
  SERVICE_INVOICE_NUMBER      = 'service_vendor_invoice_number'
  

  PICKUP_INVOICE_DATE         = 'pickup_invoice_date'
  LINE_HAUL_INVOICE_DATE      = 'line_haul_invoice_date'
  DELIVERY_INVOICE_DATE       = 'delivery_invoice_date'
  FEEDER_INVOICE_DATE         = 'feeder_invoice_date'
  SERVICE_INVOICE_DATE        = 'service_vendor_invoice_date'

  PICKUP_INVOICE_STATUS       = 'pickup_invoice_status'
  LINE_HAUL_INVOICE_STATUS    = 'line_haul_invoice_status'
  DELIVERY_INVOICE_STATUS     = 'delivery_invoice_status'
  FEEDER_INVOICE_STATUS       = 'feeder_invoice_status'
  SERVICE_INVOICE_STATUS      = 'service_vendor_invoice_status'

  PICKUP_VEHICLE_NUMBER       = 'pickup_vehicle_number'
  LINE_HAUL_VEHICLE_NUMBER    = 'line_haul_vehicle_number'
  DELEVERY_VEHICLE_NUMBER     = 'delivery_vehicle_number'
  FEEDER_VEHICLE_NUMBER       = 'feeder_vehicle_number'

  CUSTOMER_REFERENCE_NUMBER   = 'customer_reference_number'
  CUSTOMER_SHIPX_REFERENCE_NUMBER ='customer_shipx_reference_number'

  PICKUP_CUSTOMER_REFERENCE_NUMBER    = 'pickup_customer_reference_number'
  LINE_HAUL_CUSTOMER_REFERENCE_NUMBER = 'line_haul_customer_reference_number'
  DELIVERY_CUSTOMER_REFERENCE_NUMBER  = 'delivery_customer_reference_number'
  SERVICE_CUSTOMER_REFERENCE_NUMBER   = 'service_customer_reference_number'
  FEEDER_CUSTOMER_REFERENCE_NUMBER   = 'feeder_customer_reference_number'

  PICKUP_SHIPX_REFERENCE_NUMBER       = 'pickup_shipx_reference_number'
  LINE_HAUL_SHIPX_REFERENCE_NUMBER    = 'line_haul_shipx_reference_number'
  DELIVERY_SHIPX_REFERENCE_NUMBER     = 'delivery_shipx_reference_number'
  SERVICE_SHIPX_REFERENCE_NUMBER      = 'service_shipx_reference_number'
  FEEDER_SHIPX_REFERENCE_NUMBER      = 'feeder_shipx_reference_number'

  SERVICES_ACTUAL_SP                  = 'service_actual_service_provider'
  SERVICE_PROCURED_FOR                = 'service_procured_for'

  TOTAL_SELL_CHARGE_WITH_TAX          = 'total_sell_price_with_tax'
  TOTAL_BUY_CHARGE_WITH_TAX           = 'total_buy_price_with_tax'
  ORIGINAL_SELL_CHARGE_WITH_TAX       = 'original_sell_price_with_tax'
  
  SPOT_VEHICLE                        = 'spot_vehicle'
  PICKUP_SPOT_VEHICLE                 = 'pickup_spot_vehicle'
  DELIVERY_SPOT_VEHICLE               = 'delivery_spot_vehicle'
  LINE_HAUL_SPOT_VEHICLE              = 'line_haul_spot_vehicle'
  FEEDER_SPOT_VEHICLE                 = 'feeder_spot_vehicle'

  REPORT_ATTRIBUTES   = [ORIGINAL_SHIPPER_NAME, SHIPPER_NAME, NUMBER, TYPE, SERVICE, DISPATCH_DATE, DELIVERY_DATE, DELIVERY_RECORDED_DATE, SERVICE_START_DATE, SERVICE_COMPLETED_DATE, VEHICLE_TYPE, VEHICLE_NUMBER, ACTUAL_WEIGHT, ACTUAL_WEIGHT_UOM,
                         PICKUP_BRANCH, DELIVERY_BRANCH,CONSIGNOR_COMPANY,CONSIGNEE_COMPANY, CONSIGNOR_CITY, CONSIGNEE_CITY, CONSIGNOR_PIN, CONSIGNEE_PIN, ORIGIN_STATE, DESTINATION_STATE, CONSIGNOR_NAME, CONSIGNEE_NAME,
                         BILLABLE_WEIGHT, BILLABLE_WEIGHT_UOM, VOLUME, VOLUME_MEASURE, ORIGINAL_SELL_CHARGE ,TOTAL_SELL_CHARGE, PICKUP_CHARGE, LINE_HAUL_CHARGE, DELIVERY_CHARGE, FEEDER_CHARGE, SO_BUY_CHARGE, TOTAL_BUY_CHARGE,
                         GAIN_ON_TOTAL_CHARGE, CONSIGNOR_INVOICE_NO,TOTAL_PACKAGE_QUANTITY, TRANSACTION_DATE, GAIN_PERCENTAGE, LOSS_ON_TOTAL_CHARGE, LOSS_PERCENTAGE, DIFFERENCE_ON_TOTAL_CHARGE, DIFFERENCE_PERCENTAGE, CONSIGNEE_FACILITY_CODE, INVOICE_VALUE]

  ALL_ATTRIBUTES      = [TRIP_LR_NUMBERS,PICKUP_VEHICLE_NUMBER,LINE_HAUL_VEHICLE_NUMBER,DELEVERY_VEHICLE_NUMBER, FEEDER_VEHICLE_NUMBER, CUSTOMER_SHIPX_REFERENCE_NUMBER, PICKUP_SHIPX_REFERENCE_NUMBER,LINE_HAUL_SHIPX_REFERENCE_NUMBER,DELIVERY_SHIPX_REFERENCE_NUMBER, FEEDER_SHIPX_REFERENCE_NUMBER, SERVICE_SHIPX_REFERENCE_NUMBER, CUSTOMER_BA_INVOICE_NUMBER,
                         CUSTOMER_INVOICE_DATE,CUSTOMER_INVOICE_STATUS,PICKUP_INVOICE_NUMBER,LINE_HAUL_INVOICE_NUMBER,DELIVERY_INVOICE_NUMBER, FEEDER_INVOICE_NUMBER, SERVICE_INVOICE_NUMBER, LINE_HAUL_INVOICE_DATE,DELIVERY_INVOICE_DATE, FEEDER_INVOICE_DATE, SERVICE_INVOICE_DATE, PICKUP_INVOICE_DATE,
                         PICKUP_INVOICE_STATUS,LINE_HAUL_INVOICE_STATUS,DELIVERY_INVOICE_STATUS, FEEDER_INVOICE_STATUS, SERVICE_INVOICE_STATUS, CUSTOMER_REFERENCE_NUMBER,
                         PICKUP_CUSTOMER_REFERENCE_NUMBER,LINE_HAUL_CUSTOMER_REFERENCE_NUMBER,DELIVERY_CUSTOMER_REFERENCE_NUMBER, FEEDER_CUSTOMER_REFERENCE_NUMBER, SERVICE_CUSTOMER_REFERENCE_NUMBER,TOTAL_SELL_CHARGE_WITH_TAX, TOTAL_BUY_CHARGE_WITH_TAX,ORIGINAL_SELL_CHARGE_WITH_TAX,
                         SPOT_VEHICLE, PICKUP_SPOT_VEHICLE, DELIVERY_SPOT_VEHICLE, LINE_HAUL_SPOT_VEHICLE, FEEDER_SPOT_VEHICLE] + REPORT_ATTRIBUTES

  DETAIL_ATTRIBUTES   = [PICKUP_FREIGHT_CHARGE, PICKUP_OTHER_CHARGE, PICKUP_TOTAL_CHARGE, PICKUP_ACTUAL_SP, PICKUP_PROCURED_FOR, LINE_HAUL_FREIGHT_CHARGE, LINE_HAUL_ADD_KMS_CHARGE, LINE_HAUL_HANDLING_CHARGE,
                         LINE_HAUL_OTHER_CHARGE, LINE_HAUL_TOTAL_CHARGE, LINE_HAUL_ACTUAL_SP, LINE_HAUL_PROCURED_FOR, DELIVERY_FREIGHT_CHARGE, DELIVERY_ODA_CHARGE, DELIVERY_OTHER_CHARGE, DELIVERY_TOTAL_CHARGE,
                         DELIVERY_ACTUAL_SP, DELIVERY_PROCURED_FOR, FEEDER_FREIGHT_CHARGE, FEEDER_ADD_KMS_CHARGE, FEEDER_HANDLING_CHARGE, FEEDER_OTHER_CHARGE, FEEDER_TOTAL_CHARGE, 
                         FEEDER_ACTUAL_SP, FEEDER_PROCURED_FOR, SERVICE_PROCURED_FOR, SERVICES_ACTUAL_SP]
  ## for sorting
  DATE_ATTRIBUTES     = [DELIVERY_DATE, DISPATCH_DATE, SERVICE_START_DATE, SERVICE_COMPLETED_DATE]
  TIME_ATTRIBUTES     = []
  NUMERIC_ATTRIBUTES  = [ACTUAL_WEIGHT, BILLABLE_WEIGHT, VOLUME, ORIGINAL_SELL_CHARGE,TOTAL_SELL_CHARGE_WITH_TAX ,ORIGINAL_SELL_CHARGE_WITH_TAX , TOTAL_SELL_CHARGE, GAIN_ON_TOTAL_CHARGE, LOSS_ON_TOTAL_CHARGE, DIFFERENCE_ON_TOTAL_CHARGE, PICKUP_CHARGE,
                         LINE_HAUL_CHARGE, DELIVERY_CHARGE, PICKUP_FREIGHT_CHARGE, PICKUP_OTHER_CHARGE, PICKUP_TOTAL_CHARGE, LINE_HAUL_FREIGHT_CHARGE, LINE_HAUL_ADD_KMS_CHARGE,
                         LINE_HAUL_HANDLING_CHARGE, LINE_HAUL_OTHER_CHARGE, LINE_HAUL_TOTAL_CHARGE, DELIVERY_FREIGHT_CHARGE, DELIVERY_ODA_CHARGE, DELIVERY_OTHER_CHARGE, DELIVERY_TOTAL_CHARGE, SO_BUY_CHARGE,
                         FEEDER_CHARGE, FEEDER_FREIGHT_CHARGE, FEEDER_ADD_KMS_CHARGE, FEEDER_HANDLING_CHARGE, FEEDER_OTHER_CHARGE, FEEDER_TOTAL_CHARGE ]



  def initialize(attributes, user)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = @report_format != HTML_FORMAT ? (ALL_ATTRIBUTES + DETAIL_ATTRIBUTES) : ALL_ATTRIBUTES
    @selected_columns = @report_format != HTML_FORMAT ? selected_columns + DETAIL_ATTRIBUTES : selected_columns

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @current_company = user.employed_by
    @list_of_attributes = attributes

    log_time "########## start_date: #{@start_date.inspect}"
    log_time "########## end_date: #{@end_date.inspect}"
    log_time "initializtion done, prepare report now"
    prepare_report
    log_time "REPORT Preparation complete"
  end

  def prepare_report
    @record_array = []
log_time = " start #{Time.now}"
    ids = []
    if @lr == 'true'
      lr_query = Lr.joins(:cost_contributers).where("transport_order_cost_revenues.revenue_service_provider_id = ?", @current_company.id)
      states = (@date_type == ProcEfficiencyReportForm::DISPATCH_DATE ? [Lr::DISPATCHED, Lr::DELIVERED] : Lr::DELIVERED)
      lr_query = lr_query.where(state: states)
      if @date_type == ProcEfficiencyReportForm::DELIVERY_DATE
        lr_query = lr_query.where("transport_orders.delivered_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DISPATCH_DATE
        lr_query = lr_query.where("transport_orders.dispatch_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DELIVERY_RECORDED_DATE
        lr_query = lr_query.joins(:events).where("events.event_type = ? AND events.eventable_type = ? AND events.created_at BETWEEN ? AND ?",Event::DELIVERED,TransportOrder.to_s, @start_date.midnight, @end_date_plus_one.midnight)
      end
      if @shipper_id.present?
        lr_query = lr_query.where("transport_order_cost_revenues.shipper_id = ?", @shipper_id)
      end

      if @service_id.present?
        lr_query = lr_query.where(service_id: @service_id)
      end
      ids += lr_query.pluck(:id).uniq
    end

    if @trip_order == 'true'

      trip_query = TripOrder.joins(:cost_contributers).where("transport_order_cost_revenues.revenue_service_provider_id = ?", @current_company.id)
      
      if @date_type == ProcEfficiencyReportForm::DELIVERY_DATE
        trip_query = trip_query.where("delivered_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DISPATCH_DATE
        trip_query = trip_query.where("dispatch_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DELIVERY_RECORDED_DATE
        trip_query = trip_query.joins(manifest: :events).where("events.event_type = ?  AND events.created_at BETWEEN ? AND ?",Manifest::CLOSED, @start_date.midnight, @end_date_plus_one.midnight)
      end

      if @shipper_id.present?
        trip_query = trip_query.where("transport_order_cost_revenues.shipper_id = ?", @shipper_id)
      end

      if @service_id.present?
        trip_query = trip_query.where(service_id: @service_id)
      end
      ids += trip_query.pluck(:id).uniq
    end

    if @attached_vehicle_order == 'true'
      avo_query = AttachedVehicleOrder.joins(:cost_contributers).where("transport_order_cost_revenues.revenue_service_provider_id = ?", @current_company.id)
      if @date_type == ProcEfficiencyReportForm::DELIVERY_DATE ||  @date_type == ProcEfficiencyReportForm::DELIVERY_RECORDED_DATE
        avo_query = avo_query.where("transport_orders.delivered_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DISPATCH_DATE
        avo_query = avo_query.where("transport_orders.dispatch_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      end

      if @shipper_id.present?
        avo_query = avo_query.where("transport_order_cost_revenues.shipper_id = ?", @shipper_id)
      end

      if @service_id.present?
        avo_query = avo_query.where(service_id: @service_id)
      end
      ids += avo_query.pluck(:id).uniq
    end

    if @vehicle_order== 'true'
      vo_query = VehicleOrder.joins(:cost_contributers).where("transport_order_cost_revenues.revenue_service_provider_id = ?", @current_company.id)
      states = (@date_type == ProcEfficiencyReportForm::DISPATCH_DATE ? [VehicleOrder::DISPATCHED, VehicleOrder::DELIVERED] : VehicleOrder::DELIVERED)
      vo_query = vo_query.where(state: states)
      if @date_type == ProcEfficiencyReportForm::DELIVERY_DATE ||  @date_type == ProcEfficiencyReportForm::DELIVERY_RECORDED_DATE
        vo_query = vo_query.where("transport_orders.delivered_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      elsif @date_type == ProcEfficiencyReportForm::DISPATCH_DATE
        vo_query = vo_query.where("transport_orders.dispatch_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
      end
      log_time = " after date filter #{Time.now}"
      if @shipper_id.present?
        vo_query = vo_query.where("transport_order_cost_revenues.shipper_id = ?", @shipper_id)
      end

      if @service_id.present?
        vo_query = vo_query.where(service_id: @service_id)
      end
      ids += vo_query.pluck(:id).uniq
    end

    if @service_order== 'true'
      so_query = SuppServiceOrderBill.joins(:cost_contributers).where("transport_order_cost_revenues.revenue_service_provider_id = ?", @current_company.id)
      states = (@date_type == ProcEfficiencyReportForm::DISPATCH_DATE ? [TransportOrder::DISPATCHED, TransportOrder::DELIVERED] : TransportOrder::DELIVERED)
      so_query = so_query.where(state: states)
      if @date_type == ProcEfficiencyReportForm::DELIVERY_DATE ||  @date_type == ProcEfficiencyReportForm::DELIVERY_RECORDED_DATE
        so_query = so_query.joins(:supplementary_service_order_for_customer_bill).merge(SupplementaryServiceOrder.where("actual_completion_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight))
      elsif @date_type == ProcEfficiencyReportForm::DISPATCH_DATE
        so_query = so_query.joins(:supplementary_service_order_for_customer_bill).merge(SupplementaryServiceOrder.where("start_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight))
      end
      log_time = " after date filter #{Time.now}"
      if @shipper_id.present?
        so_query = so_query.where("transport_order_cost_revenues.shipper_id = ?", @shipper_id)
      end

      if @service_id.present?
        so_query = so_query.where(service_id: @service_id)
      end
      ids += so_query.pluck(:id).uniq
    end

    log_time = " before preload filter #{Time.now}"

      ids.each_slice(400) do |batch|
	tos = TransportOrder.where(id: batch).preload(relations_to_preload).all
      
        tos.each do |to|
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[NUMBER]                  = @report_format == HTML_FORMAT ? to : to.is_a?(TripOrder) ? to.try(:manifest).try(:number) : to.is_a?(AttachedVehicleOrder) || to.is_a?(SuppServiceOrderBill) ? to.transport_order_reference : to.try(:number)
          record_obj[TYPE]                    = to.type == "SuppServiceOrderBill" ? "ServiceOrder" : to.type
          record_obj[SHIPPER_NAME]            = to.try(:shipper).try(:name)
          record_obj[ORIGINAL_SHIPPER_NAME]   = to.is_a?(Lr) ? to.try(:original_shipper_name) : to.try(:shipper).try(:name)
          record_obj[SERVICE]                 = to.is_a?(TripOrder) ? to.manifest.try(:service_option).try(:full_name) : to.is_a?(SuppServiceOrderBill) ? to.supplementary_service_order&.provided_service_option_name : to.service_name
          record_obj[DISPATCH_DATE]           = to.is_a?(SuppServiceOrderBill) ? nil : get_datetime(to.dispatch_date)
          record_obj[DELIVERY_DATE]           = to.is_a?(SuppServiceOrderBill) ?  nil : to.delivered_at.present? ? get_datetime(to.delivered_at) : to.is_a?(AttachedVehicleOrder) ? get_datetime(to.created_at) : ""
          record_obj[DELIVERY_RECORDED_DATE]  = to.is_a?(Lr) ? to.delivery_event_recorded_at.present? ? get_datetime(to.delivery_event_recorded_at) : get_datetime(to.delivered_at) : to.is_a?(SuppServiceOrderBill) ? nil : get_datetime(to.delivered_at) 
          record_obj[SERVICE_START_DATE]      = to.is_a?(SuppServiceOrderBill) ? get_datetime(to&.supplementary_service_order&.start_date) : nil
          record_obj[SERVICE_COMPLETED_DATE]  = to.is_a?(SuppServiceOrderBill) ? get_datetime(to&.supplementary_service_order&.actual_completion_date) : nil
          record_obj[VEHICLE_TYPE]            = to.truck_category.try(:name)
          record_obj[VEHICLE_NUMBER]          = to.respond_to?(:vehicle_number) ? to.try(:vehicle_number).presence || to.try(:pickup_vehicle_number) : nil
          record_obj[PICKUP_BRANCH]           = to.try(:serving_facility_at_origin).try(:name)
          record_obj[DELIVERY_BRANCH]         = to.try(:serving_facility_at_destination).try(:name)
          record_obj[CONSIGNOR_COMPANY]       = to.try(:consignor_company_name)
          record_obj[CONSIGNEE_COMPANY]       = to.try(:consignee_company_name)
          record_obj[CONSIGNEE_FACILITY_CODE] = to.try(:consignee_address).try(:code)
          record_obj[INVOICE_VALUE]           = to.try(:consignment_value)
          record_obj[TRIP_LR_NUMBERS]         = to.lrs.map(&:number).join(', ') if selected_columns.include?("trip_lr_numbers") && to.is_a?(TripOrder) && to.try(:lrs).present?
          record_obj[CONSIGNOR_CITY]          = to.try(:consignor_city)
          record_obj[CONSIGNEE_CITY]          = to.try(:consignee_city)
          record_obj[CONSIGNOR_PIN]           = to.try(:consignor_pin)
          record_obj[CONSIGNEE_PIN]           = to.try(:consignee_pin)
          record_obj[CONSIGNOR_NAME]          = to.try(:consignor_name)
          record_obj[CONSIGNEE_NAME]          = to.try(:consignee_name)
          record_obj[ORIGIN_STATE]            = to.consignor_state.present? ? to.consignor_state : to.consignor_address.try(:state)
          record_obj[DESTINATION_STATE]       = to.consignee_state.present? ? to.consignee_state : to.consignee_address.try(:state)
          record_obj[ACTUAL_WEIGHT]           = to.weight
          record_obj[ACTUAL_WEIGHT_UOM]       = to.weight_measure
          record_obj[BILLABLE_WEIGHT]         = to.actual_chargeable_weight_in_measure.round(3)
          record_obj[BILLABLE_WEIGHT_UOM]     = to.weight_measure
          record_obj[VOLUME]                  = to.volume
          record_obj[VOLUME_MEASURE]          = to.volume_measure
          record_obj[CUSTOMER_INVOICE_DATE]     = get_datetime(to.invoice.try(:invoice_date))
          record_obj[CUSTOMER_INVOICE_STATUS]   = to.invoice.try(:status).try(:humanize)
          record_obj[CUSTOMER_REFERENCE_NUMBER] = to.invoice.try(:customer_ref_number)
          record_obj[CUSTOMER_SHIPX_REFERENCE_NUMBER] = to.invoice.try(:id)
          record_obj[CUSTOMER_BA_INVOICE_NUMBER] =to.invoice.try(:number)
          record_obj[SPOT_VEHICLE] = y_or_n(to.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)
    
    
          total_sell_price  = to.total_invoice_amount.to_f
          total_sell_price_with_tax = to.total_charge.to_f
          record_obj[TOTAL_SELL_CHARGE]       = number_to_currency(total_sell_price)
          record_obj[ORIGINAL_SELL_CHARGE]    = to.outsourced_from_lr_id.present? ? number_to_currency(to.try(:outsourced_from_lr).try(:total_invoice_amount).to_f) : number_to_currency(total_sell_price)
    
          pickup                    = to.cost_contributers.select{|cc| !cc.try(:cost_contributer).is_a?(SuppServiceOrderBill) && cc.is_pickup?}.sort_by(&:created_at).compact
          delivery                  = to.cost_contributers.select{|cc| !cc.try(:cost_contributer).is_a?(SuppServiceOrderBill) && !cc.is_pickup? && cc.is_delivery?}.sort_by(&:created_at).compact
          line_haul                 = to.cost_contributers.select{|cc| ![pickup, delivery].flatten.include?(cc) && cc.is_line_haul? && !cc.try(:cost_contributer).is_a?(SuppServiceOrderBill)}.compact
          feeder                    = to.cost_contributers.select{|cc| ![pickup, delivery].flatten.include?(cc) && cc.is_feeder?}.sort_by(&:created_at).compact
          so_vendor_bills           = to.cost_contributers.select{|cc| cc.try(:cost_contributer).is_a?(SuppServiceOrderBill) && cc.try(:cost_contributer).try(:vendor_bill?) }.sort_by(&:created_at).compact
          
          record_obj[PICKUP_CHARGE]           = number_to_currency(pickup.map{ |to| (to.try(:cost_contributer).try(:total_charge).to_f * to.try(:cost_percentage).to_f) / 100  }.sum)
          record_obj[LINE_HAUL_CHARGE]        = number_to_currency(line_haul.map{ |to| (to.try(:cost_contributer).try(:total_charge).to_f * to.try(:cost_percentage).to_f) / 100  }.sum)
          record_obj[DELIVERY_CHARGE]         = number_to_currency(delivery.map{ |to| (to.try(:cost_contributer).try(:total_charge).to_f * to.try(:cost_percentage).to_f) / 100  }.sum)
          record_obj[FEEDER_CHARGE]           = number_to_currency(feeder.map{ |to| (to.try(:cost_contributer).try(:total_charge).to_f * to.try(:cost_percentage).to_f) / 100  }.sum)
          record_obj[SO_BUY_CHARGE]           = number_to_currency(so_vendor_bills.map{|to| (to.try(:cost_contributer).try(:total_charge).to_f * to.try(:cost_percentage).to_f) /100 }.sum)
    
          total_buy_price   = (to.cost_contributers.map{ |to| (to&.cost_contributer&.total_invoice_amount.to_f * to.cost_percentage) / 100  }.sum).to_f
          total_buy_price_with_tax   = (to.cost_contributers.map{ |to| (to&.cost_contributer&.total_charge.to_f * to.cost_percentage) / 100  }.sum).to_f
          record_obj[TOTAL_BUY_CHARGE]        = @report_format == HTML_FORMAT ? [to.id, number_to_currency(total_buy_price)] : number_to_currency(total_buy_price)
    
          record_obj[TOTAL_SELL_CHARGE_WITH_TAX] = number_to_currency(total_sell_price_with_tax)
          record_obj[TOTAL_BUY_CHARGE_WITH_TAX]  = @report_format == HTML_FORMAT ? [to.id, number_to_currency(total_buy_price_with_tax)] : number_to_currency(total_buy_price_with_tax)
          record_obj[ORIGINAL_SELL_CHARGE_WITH_TAX] = to.outsourced_from_lr_id.present? ? number_to_currency(to.try(:outsourced_from_lr).try(:total_charge).to_f) : number_to_currency(total_sell_price_with_tax)
    
          difference  = (total_sell_price - total_buy_price).to_f
    
          record_obj[DIFFERENCE_ON_TOTAL_CHARGE]  = difference > 0.00 ? "+#{number_to_currency(difference)}" : number_to_currency(difference)
          record_obj[DIFFERENCE_PERCENTAGE]       = difference > 0.00 ? percentage_for(total_sell_price, difference.abs) : percentage_for(total_buy_price, difference.abs)
          record_obj[GAIN_ON_TOTAL_CHARGE]        = difference > 0 ? number_to_currency(difference) : '0.0'
          record_obj[GAIN_PERCENTAGE]             = difference > 0 ? percentage_for(total_sell_price, difference.abs) : '0.0 %'
          record_obj[LOSS_ON_TOTAL_CHARGE]        = difference < 0 ? number_to_currency(difference).gsub("-","") : '0.0'
          record_obj[LOSS_PERCENTAGE]             = difference < 0 ? percentage_for(total_buy_price, difference.abs) : '0.0 %'
          record_obj[CONSIGNOR_INVOICE_NO]      = to.is_a?(Lr) ? to.try(:invoice_number) : to.is_a?(TripOrder) ? to.reference_number : "" 
          record_obj[TRANSACTION_DATE]          = to.is_a?(AttachedVehicleOrder) ? get_date(to.vehicle_arrived_at) : get_date(to.transaction_date)
          record_obj[TOTAL_PACKAGE_QUANTITY]    = to.is_a?(SuppServiceOrderBill) ? nil : to.try(:number_of_packages)
    
          record_obj[PICKUP_VEHICLE_NUMBER]       = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:vehicle_number) if cc.try(:cost_contributer).respond_to?(:vehicle_number) }.compact.uniq.join(', ') : ''  if selected_columns.include?("pickup_vehicle_number")
          record_obj[LINE_HAUL_VEHICLE_NUMBER]    = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:vehicle_number)  if cc.try(:cost_contributer).respond_to?(:vehicle_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("line_haul_vehicle_number")
          record_obj[FEEDER_VEHICLE_NUMBER]    = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:vehicle_number)  if cc.try(:cost_contributer).respond_to?(:vehicle_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("feeder_vehicle_number")
          record_obj[DELEVERY_VEHICLE_NUMBER]     = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:vehicle_number) if cc.try(:cost_contributer).respond_to?(:vehicle_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("delivery_vehicle_number")
        
          record_obj[PICKUP_INVOICE_NUMBER]    = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:number) }.compact.uniq.join(', ') : '' if selected_columns.include?("pickup_invoice_number")
          record_obj[LINE_HAUL_INVOICE_NUMBER] = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:number)  }.compact.uniq.join(', ') : '' if selected_columns.include?("line_haul_invoice_number")
          record_obj[FEEDER_INVOICE_NUMBER] = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:number)  }.compact.uniq.join(', ') : '' if selected_columns.include?(FEEDER_INVOICE_NUMBER)
          record_obj[DELIVERY_INVOICE_NUMBER]  = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:number) }.compact.uniq.join(', ') : '' if selected_columns.include?("delivery_invoice_number")
          record_obj[SERVICE_INVOICE_NUMBER]   = so_vendor_bills.present? ? so_vendor_bills.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:number)}.compact.uniq.join(', ') : '' if selected_columns.include?(SERVICE_INVOICE_NUMBER)
    
          record_obj[PICKUP_INVOICE_DATE]    = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:invoice_date) }.map{|date| get_datetime(date)}.compact.uniq.join(', ')  : '' if selected_columns.include?("pickup_invoice_date")
          record_obj[LINE_HAUL_INVOICE_DATE] = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:invoice_date) }.map{|date| get_datetime(date)}.compact.uniq.join(', ')  : '' if selected_columns.include?("line_haul_invoice_date")
          record_obj[FEEDER_INVOICE_DATE] = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:invoice_date) }.map{|date| get_datetime(date)}.compact.uniq.join(', ')  : '' if selected_columns.include?(FEEDER_INVOICE_DATE)
          record_obj[DELIVERY_INVOICE_DATE]  = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:invoice_date) }.map{|date| get_datetime(date)}.compact.uniq.join(', ')   : '' if selected_columns.include?("delivery_invoice_date")
          record_obj[SERVICE_INVOICE_DATE]   = so_vendor_bills.present? ? so_vendor_bills.map{|cc| cc.try(:cost_contributer).try(:invoice).try(:invoice_date )}.map{|date| get_datetime(date)}.compact.uniq.join(', ')  : '' if selected_columns.include?(SERVICE_INVOICE_DATE)
    
          record_obj[PICKUP_INVOICE_STATUS]    = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:status).try(:humanize) }.compact.uniq.join(', ') : ''  if selected_columns.include?("pickup_invoice_status")
          record_obj[LINE_HAUL_INVOICE_STATUS] = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:status).try(:humanize)  }.compact.uniq.join(', ') : '' if selected_columns.include?("line_haul_invoice_status")
          record_obj[FEEDER_INVOICE_STATUS] = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:status).try(:humanize)  }.compact.uniq.join(', ') : '' if selected_columns.include?(FEEDER_INVOICE_STATUS)
          record_obj[DELIVERY_INVOICE_STATUS]  = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:status).try(:humanize)  }.compact.uniq.join(', ') : ''  if selected_columns.include?("delivery_invoice_status")
          record_obj[SERVICE_INVOICE_STATUS]  = so_vendor_bills.present? ? so_vendor_bills.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:status).try(:humanize)  }.compact.uniq.join(', ') : ''  if selected_columns.include?(SERVICE_INVOICE_STATUS)
          
          record_obj[PICKUP_CUSTOMER_REFERENCE_NUMBER]    = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:customer_ref_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("pickup_customer_reference_number")
          record_obj[LINE_HAUL_CUSTOMER_REFERENCE_NUMBER] = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:customer_ref_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("line_haul_customer_reference_number")
          record_obj[FEEDER_CUSTOMER_REFERENCE_NUMBER] = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:customer_ref_number) }.compact.uniq.join(', ') : '' if selected_columns.include?(FEEDER_CUSTOMER_REFERENCE_NUMBER)
          record_obj[DELIVERY_CUSTOMER_REFERENCE_NUMBER]  = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:customer_ref_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("delivery_customer_reference_number")
          record_obj[SERVICE_CUSTOMER_REFERENCE_NUMBER]  = so_vendor_bills.present? ? so_vendor_bills.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:customer_ref_number) }.compact.uniq.join(', ') : '' if selected_columns.include?("service_customer_reference_number")
    
        
          record_obj[PICKUP_SHIPX_REFERENCE_NUMBER]    = pickup.present? ? pickup.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:id) }.compact.uniq.join(', ') : '' if selected_columns.include?("pickup_shipx_reference_number")
          record_obj[LINE_HAUL_SHIPX_REFERENCE_NUMBER] = line_haul.present? ? line_haul.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:id) }.compact.uniq.join(', ') : '' if selected_columns.include?("line_haul_shipx_reference_number")
          record_obj[FEEDER_SHIPX_REFERENCE_NUMBER] = feeder.present? ? feeder.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:id) }.compact.uniq.join(', ') : '' if selected_columns.include?(FEEDER_SHIPX_REFERENCE_NUMBER)
          record_obj[DELIVERY_SHIPX_REFERENCE_NUMBER]  = delivery.present? ? delivery.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:id) }.compact.uniq.join(', ') : '' if selected_columns.include?("delivery_shipx_reference_number")
          record_obj[SERVICE_SHIPX_REFERENCE_NUMBER]  = so_vendor_bills.present? ? so_vendor_bills.map { |cc| cc.try(:cost_contributer).try(:invoice).try(:id) }.compact.uniq.join(', ') : '' if selected_columns.include?("service_shipx_reference_number")
    
          record_obj[PICKUP_SPOT_VEHICLE]       = pickup.present? ? pickup.map { |cc| y_or_n(cc&.cost_contributer&.market_vehicle?) }.compact.uniq.join(', ') : '' if selected_columns.include?(PICKUP_SPOT_VEHICLE)
          record_obj[LINE_HAUL_SPOT_VEHICLE]    = line_haul.present? ? line_haul.map { |cc| y_or_n(cc&.cost_contributer&.market_vehicle?) }.compact.uniq.join(', ') : '' if selected_columns.include?(LINE_HAUL_SPOT_VEHICLE)
          record_obj[DELIVERY_SPOT_VEHICLE]     = delivery.present? ? delivery.map { |cc| y_or_n(cc&.cost_contributer&.market_vehicle?) }.compact.uniq.join(', ') : '' if selected_columns.include?(DELIVERY_SPOT_VEHICLE)
          record_obj[FEEDER_SPOT_VEHICLE]       = feeder.present? ? feeder.map { |cc| y_or_n(cc&.cost_contributer&.market_vehicle?) }.compact.uniq.join(', ') : '' if selected_columns.include?(FEEDER_SPOT_VEHICLE)
          
          if @report_format != HTML_FORMAT
            record_obj[PICKUP_FREIGHT_CHARGE]     = number_to_currency(pickup.map{|cc| cc.try(:cost_contributer).try(:freight_charge)}.compact.sum)
            record_obj[PICKUP_TOTAL_CHARGE]       = number_to_currency(pickup.map{|cc| cc.try(:cost_contributer).try(:total_charge)}.compact.sum)
            record_obj[PICKUP_OTHER_CHARGE]       = number_to_currency(find_other_charge_by(record_obj[PICKUP_TOTAL_CHARGE], record_obj[PICKUP_FREIGHT_CHARGE]))
            record_obj[PICKUP_ACTUAL_SP]          = pickup.present? ? pickup.map{|cc| cc.try(:cost_service_provider).try(:name)}.compact.uniq.join(', ') : ''
            record_obj[PICKUP_PROCURED_FOR]       = pickup.present? ? pickup.map{|cc| cc.try(:cost_contributer).try(:transport_order_reference)}.compact.uniq.join(', ') : ''
    
            record_obj[LINE_HAUL_FREIGHT_CHARGE]     = number_to_currency(line_haul.map{|cc| cc.try(:cost_contributer).try(:freight_charge)}.compact.sum)
            record_obj[LINE_HAUL_ADD_KMS_CHARGE]     = number_to_currency(line_haul.map{|cc| cc.try(:cost_contributer).try(:additional_kms_charge)}.compact.sum)
            record_obj[LINE_HAUL_HANDLING_CHARGE]    = number_to_currency(line_haul.map{|cc| cc.try(:cost_contributer).try(:handling_charge)}.compact.sum)
            record_obj[LINE_HAUL_TOTAL_CHARGE]       = number_to_currency(line_haul.map{|cc| cc.try(:cost_contributer).try(:total_charge)}.compact.sum)
            record_obj[LINE_HAUL_OTHER_CHARGE]       = number_to_currency(find_other_charge_by(record_obj[LINE_HAUL_TOTAL_CHARGE], [record_obj[LINE_HAUL_FREIGHT_CHARGE], record_obj[LINE_HAUL_ADD_KMS_CHARGE], record_obj[LINE_HAUL_HANDLING_CHARGE]]))
            record_obj[LINE_HAUL_ACTUAL_SP]          = line_haul.present? ? line_haul.map{|cc| cc.try(:cost_service_provider).try(:name)}.compact.uniq.join(', ') : ''
            record_obj[LINE_HAUL_PROCURED_FOR]       = line_haul.present? ? line_haul.map{|cc| cc.try(:cost_contributer).try(:transport_order_reference)}.compact.uniq.join(', ') : ''
    
            record_obj[FEEDER_FREIGHT_CHARGE]     = number_to_currency(feeder.map{|cc| cc.try(:cost_contributer).try(:freight_charge)}.sum)
            record_obj[FEEDER_ADD_KMS_CHARGE]     = number_to_currency(feeder.map{|cc| cc.try(:cost_contributer).try(:additional_kms_charge)}.sum)
            record_obj[FEEDER_HANDLING_CHARGE]    = number_to_currency(feeder.map{|cc| cc.try(:cost_contributer).try(:handling_charge)}.sum)
            record_obj[FEEDER_TOTAL_CHARGE]       = number_to_currency(feeder.map{|cc| cc.try(:cost_contributer).try(:total_charge)}.sum)
            record_obj[FEEDER_OTHER_CHARGE]       = number_to_currency(find_other_charge_by(record_obj[FEEDER_TOTAL_CHARGE], [record_obj[FEEDER_FREIGHT_CHARGE], record_obj[FEEDER_ADD_KMS_CHARGE], record_obj[FEEDER_HANDLING_CHARGE]]))
            record_obj[FEEDER_ACTUAL_SP]          = feeder.present? ? feeder.map{|cc| cc.try(:cost_service_provider).try(:name)}.compact.uniq.join(', ') : ''
            record_obj[FEEDER_PROCURED_FOR]       = feeder.present? ? feeder.map{|cc| cc.try(:cost_contributer).try(:transport_order_reference)}.compact.uniq.join(', ') : ''
    
            record_obj[DELIVERY_FREIGHT_CHARGE]     = number_to_currency(delivery.map{|cc| cc.try(:cost_contributer).try(:freight_charge)}.compact.sum)
            record_obj[DELIVERY_ODA_CHARGE]         = number_to_currency(delivery.map{|cc| cc.try(:cost_contributer).try(:oda_charge)}.compact.sum)
            record_obj[DELIVERY_TOTAL_CHARGE]       = number_to_currency(delivery.map{|cc| cc.try(:cost_contributer).try(:total_charge)}.compact.sum)
            record_obj[DELIVERY_OTHER_CHARGE]       = number_to_currency(find_other_charge_by(record_obj[DELIVERY_TOTAL_CHARGE], [record_obj[DELIVERY_FREIGHT_CHARGE], record_obj[DELIVERY_ODA_CHARGE]]))
            record_obj[DELIVERY_ACTUAL_SP]          = delivery.present? ? delivery.map{|cc| cc.try(:cost_service_provider).try(:name)}.compact.uniq.join(', ') : ''
            record_obj[DELIVERY_PROCURED_FOR]       = delivery.present? ? delivery.map{|cc| cc.try(:cost_contributer).try(:transport_order_reference)}.compact.uniq.join(', ') : ''
          
            record_obj[SERVICE_PROCURED_FOR]        = so_vendor_bills.present? ? so_vendor_bills.map{|cc| cc.try(:cost_contributer).try(:transport_order_reference)}.compact.uniq.join(', ') : ''
            record_obj[SERVICES_ACTUAL_SP]          = so_vendor_bills.present? ? so_vendor_bills.map{|cc| cc.try(:cost_service_provider).try(:name)}.compact.uniq.join(', ') : ''
          end
    
          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
        end
      end
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def list_of_attributes
    @list_of_attributes["selected_columns"] += DETAIL_ATTRIBUTES
    @list_of_attributes["start_date"] = @start_date
    @list_of_attributes["end_date"] = @end_date
    @list_of_attributes["report_format"] = CSV_FORMAT
    return @list_of_attributes
  end

  def criterias_header
    criterias =['','','','']

    criterias.push 'DATE RANGE'
    criterias.push "From #{get_date(@start_date)} to #{get_date(@end_date)} ( #{@date_type.try(:titleize)} )"

    if @shipper_id.present?
      criterias.push 'CUSTOMER'
      criterias.push Company.find_by_id(@shipper_id).try(:name)
      criterias.push ''
    end
    if @service_id.present?
      criterias.push 'SERVICE'
      criterias.push Service.find_by_id(@service_id).try(:name)
      criterias.push ''
    end

    return criterias
  end

  def log_time(str)
    #memory_usage = 'RAM USAGE: ' + `pmap #{Process.pid} | tail -1`[10,40].strip
    @my_logger.info "########### #{str}"
  end

  private
  def relations_to_preload(type=nil)
    common_relations_to_preload +
      addnl_preload_relations(type)
  end

  def common_relations_to_preload
    return @common_relations_to_preload if @common_relations_to_preload.present?

    cost_contributor_relations = [:charge_line_items, :vehicle, :transport_order_extension, :invoice,
                                  { provided_service_option: :provided_service, attached_vehicle: :vehicle }]

    @common_relations_to_preload = [:service, :shipper, :service_provider, :truck_category, :vehicle,
                                    :consignor_address, :consignee_address, :provided_service_option, :provided_service,
                                    :serving_facility_at_origin, :serving_facility_at_destination,
                                    :transport_order_extension, :charge_line_items, :contract, :invoice,
                                    { quote: :requestable,
                                      outsourced_from_lr: [:shipper, :charge_line_items, :consignment_invoice, { lr_contents: :product }],
                                      secondary_transport_orders: { provided_service_option: :provided_service },
                                      cost_contributers: [:cost_service_provider, { cost_contributer: cost_contributor_relations }] }]

    @common_relations_to_preload
  end
  def addnl_preload_relations(type=nil)
    case type
    when :lr
      [:consignment_invoice, { lr_contents: :product }]
    when :trip_order
      [ { lrs: [:consignment_invoice, :service_provider,
                { lr_contents: :product, provided_service_option: :provided_service }],
          manifest: [:service_provider, { service_option: :service }]}]
    when :avo
      [{attached_vehicle: :vehicle}, :transport_orders]
    when :sso
      [{supplementary_service_order_for_customer_bill: [{provided_service_option: :provided_service}, :provided_for]}]
    else
      []
    end
  end

end
