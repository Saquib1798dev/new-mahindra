require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehiclePlReportTripList
  include VehiclePlReportHelper
  attr_accessor *VehiclePlReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  TYPE                        = 'type'
  VEHICLE                     = 'vehicle'
  DISPATCH_DATE               = 'dispatch_date'
  TOTAL_TRIPS                 = 'total_trips'
  TOTAL_REVENUES              = 'total_revenues'
  TOTAL_EXPENSES              = 'total_expenses'
  LANE                        = 'lane'
  OVERALL_PROFIT_LOSS         = 'overall_profit_loss'
  P_L_PERCENTAGE              = 'profit_and_loss_percentage'
  VEHICLE_TOTAL_KMS           = 'vehicle_total_kms'
  HSD_EXPENSES                = 'hsd_expenses'
  TOTAL_WEIGHT                = 'total_weight'
  TOTAL_CHARGABLE_WEIGHT      = 'total_chargable_weight'
  TOLL_EXPENSES               = 'toll_expenses'
  FREIGHT_EXPENSES            = 'freight_expenses'
  LOADING_EXPENSES            = 'loading_expenses'
  UNLOADING_EXPENSES          = 'unloading_expenses'
  TOTAL_OTHER_EXPENSES        = 'total_other_expenses'
  ODO_METER_START             = 'odometer_start'
  FOOD_EXPENSES               = 'food_expenses'
  ODO_METER_END               = 'odometer_end'
  BALANCE_PAYABLE             = 'balance_payable'
  BALANCE_RECEIVABLE          = 'balance_receivable'
  ENROUTE_EXPENSES            = 'enroute_expenses'
  NUMBER                      = 'number'
  VEHICLE_PROVIDER            = 'vehicle_provider'
  DISPATCH_LOCATION           = 'dispatch_location'
  REQUESTABLE_NUMBER          = 'lr_or_trip#'

  REPORT_ATTRIBUTES   = [TYPE,VEHICLE,REQUESTABLE_NUMBER,DISPATCH_DATE,LANE,NUMBER,TOTAL_REVENUES, TOTAL_EXPENSES,BALANCE_PAYABLE,BALANCE_RECEIVABLE, OVERALL_PROFIT_LOSS, P_L_PERCENTAGE, VEHICLE_TOTAL_KMS,FREIGHT_EXPENSES, HSD_EXPENSES, TOLL_EXPENSES,
                         LOADING_EXPENSES,DISPATCH_LOCATION,VEHICLE_PROVIDER,TOTAL_CHARGABLE_WEIGHT,TOTAL_WEIGHT,ENROUTE_EXPENSES,FOOD_EXPENSES, UNLOADING_EXPENSES, TOTAL_OTHER_EXPENSES, ODO_METER_START, ODO_METER_END]
  DETAIL_ATTRIBUTES = ''


  def initialize(attributes, user)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    @ordered_keys = REPORT_ATTRIBUTES
    @selected_columns = REPORT_ATTRIBUTES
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
    challans = ''
    attached_orders = ''
    vehicle_id = Vehicle.find_by_registration_number(@vehicle_number) if @vehicle_number.present?
    log_time = " start #{Time.now}"
      
      if vehicle_id.present? || @vehicle_number.blank?
      if VehiclePlReportForm::MARKET_VEHICLE == @type
        transport_orders = challans('unattached')
      elsif VehiclePlReportForm::ATTACHED_VEHICLE == @type
        transport_orders = attached_vehicle_orders + challans('attached')
      else
        transport_orders = attached_vehicle_orders + challans('both')
      end
    end

     # orders = challans.present? ? (attached_orders.present? ? challans+attached_orders : challans) : (attached_orders.present? ? attached_orders : [])
      transport_orders.each do |order|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[VEHICLE]                = order.try(:vehicle_number)
        record_obj[TYPE]                   = (order.is_a?(AttachedVehicleOrder) && order.attached_vehicle_id.blank?) ? 'Daily Vehicle' : order.type
        record_obj[NUMBER]                 = @report_format == HTML_FORMAT ?  order : order.is_a?(AttachedVehicleOrder) ? order.transport_order_reference : order.try(:number)
        record_obj[DISPATCH_DATE]          = order.dispatch_date.try(:to_date)
        total_expenses,total_sell_price    = get_total_expenses_sell_price(order)
        balance_payable,balance_receivable = get_balance_payable_receivable(order)
        overall_profit_loss = (total_sell_price-total_expenses).to_f.round(2)
        gain_percentage = overall_profit_loss > 0 ? percentage_for(total_sell_price, overall_profit_loss.abs) : 0.0
        loss_percentage = overall_profit_loss < 0 ? percentage_for(total_expenses, overall_profit_loss.abs) : 0.0
        profit_and_loss_percentage = gain_percentage.to_f > 0 ? "#{gain_percentage}" : "-#{loss_percentage}"

        hsd_expenses = order.charge_for(TransportOrder::HSD_CHARGE[:description]).to_f
        food_expenses = order.charge_for(TransportOrder::FOOD_CHARGE[:description]).to_f
        enroute_expenses = order.charge_for(TransportOrder::ENROUTE_CHARGE[:description]).to_f
        toll_expenses = order.charge_for(TransportOrder::TOLL_CHARGE[:description]).to_f
        freight_expenses = order.charge_for(RatingRule::FREIGHT_CHARGE).to_f
        loading_expenses = order.charge_for(TransportOrder::LOADING_CHARGE[:description]).to_f
        unloading_expenses = order.charge_for(TransportOrder::UNLOADING_CHARGE[:description]).to_f
        record_obj[REQUESTABLE_NUMBER]      = order.requestable.presence && order.requestable.try(:number)
        record_obj[LANE]                    = order.respond_to?(:lane_from_requestable) ? order.lane_from_requestable.presence.try(:name) : ''
        record_obj[VEHICLE_PROVIDER]        = order.service_provider_name
        record_obj[DISPATCH_LOCATION]       = dispatch_location(order)
        record_obj[TOTAL_WEIGHT]            = get_total_weight(order)
        record_obj[TOTAL_CHARGABLE_WEIGHT]  = get_total_chargable_weight(order)
        record_obj[TOTAL_REVENUES]          = number_to_currency(total_sell_price)
        record_obj[TOTAL_EXPENSES]          = number_to_currency(total_expenses)
        record_obj[BALANCE_PAYABLE]         = number_to_currency(balance_payable)
        record_obj[BALANCE_RECEIVABLE]      = number_to_currency(balance_receivable)
        record_obj[OVERALL_PROFIT_LOSS]     = number_to_currency(overall_profit_loss)
        record_obj[P_L_PERCENTAGE]          = profit_and_loss_percentage
        record_obj[VEHICLE_TOTAL_KMS]       = order.distance_ran.to_f
        record_obj[HSD_EXPENSES]            = number_to_currency(hsd_expenses)
        record_obj[FOOD_EXPENSES]           = number_to_currency(food_expenses)
        record_obj[ENROUTE_EXPENSES]        = number_to_currency(enroute_expenses)
        record_obj[TOLL_EXPENSES]           = number_to_currency(toll_expenses)
        record_obj[FREIGHT_EXPENSES]        = number_to_currency(freight_expenses)
        record_obj[LOADING_EXPENSES]        = number_to_currency(loading_expenses)
        record_obj[UNLOADING_EXPENSES]      = number_to_currency(unloading_expenses)
        record_obj[TOTAL_OTHER_EXPENSES]    = number_to_currency(total_expenses-freight_expenses)
        record_obj[ODO_METER_START]         = order.odometer_start
        record_obj[ODO_METER_END]           = order.odometer_end

        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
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

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def find_percentage(price,cost)
    return 0 if price == 0
    percentage = "#{(((price-cost)/price)*100).to_f.round(2)} %"
  end

  def dispatch_location(order)
    return nil unless order.is_a?(Challan)
    ev = order.events.detect{|e| e.event_type == Event::DISPATCHED }
    ev.try(:event_location_facility).try(:name)
  end

  def list_of_attributes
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

   def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end
end
