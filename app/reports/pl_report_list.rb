require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class PlReportList
  attr_accessor *PlReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  TYPE                        = 'type'
  MARKET_VEHICLE              = 'market_vehicle'
  PROVIDED_VEHICLE            = 'provided_vehicle'
  ATTACHED_VEHICLE            = 'attached_vehicle'
  TOTAL_REVENUES              = 'total_revenues'
  TOTAL_EXPENSES              = 'total_expenses'
  OVERALL_PROFIT_LOSS         = 'overall_profit_loss'
  P_L_PERCENTAGE              = 'profit_and_loss_percentage'
  FREIGHT_CHARGE              = 'freight_charge'
  TOTAL_OTHER_EXPENSES        = 'total_other_expenses'
  NUMBER                      = 'number'
  SERVICE                     = 'service_name'
  DISPATCH_DATE               = 'dispatch_date'
  DELIVERY_DATE               = 'deliver_date'
  VEHICLE_TYPE                = 'vehicle_type'
  VEHICLE_NUMBER              = 'vehicle_number'
  ACTUAL_WEIGHT               = 'actual_weight'
  ACTUAL_WEIGHT_UOM           = 'actual_weight_uom'
  BILLABLE_WEIGHT             = 'billable_weight'
  BILLABLE_WEIGHT_UOM         = 'billable_weight_uom'
  SHIPPER_NAME                = 'shipper_name'
  CONSIGNOR_NAME              = 'consignor_name'
  CONSIGNEE_NAME              = 'consignee_name'
  CONSIGNOR_CITY_STATE        = 'consignor_city/_state'
  CONSIGNEE_CITY_STATE        = 'consignee_city/_state'
  DIFFERENCE_ON_TOTAL_CHARGE  = 'difference_on_total'
  DIFFERENCE_PERCENTAGE       = 'difference_percentage'

  REPORT_ATTRIBUTES   = [SHIPPER_NAME, TYPE, NUMBER, SERVICE, DISPATCH_DATE,DELIVERY_DATE,TOTAL_REVENUES,TOTAL_EXPENSES,DIFFERENCE_ON_TOTAL_CHARGE,DIFFERENCE_PERCENTAGE,VEHICLE_NUMBER,VEHICLE_TYPE,CONSIGNOR_CITY_STATE,CONSIGNEE_CITY_STATE]



  def initialize(attributes, user)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = REPORT_ATTRIBUTES
    @selected_columns = REPORT_ATTRIBUTES
    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############
    @date_range_type = "date_range"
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
  log_time = " start #{Time.now}"
      types = [MARKET_VEHICLE,PROVIDED_VEHICLE,ATTACHED_VEHICLE]
      if @type == MARKET_VEHICLE.humanize || @type == ATTACHED_VEHICLE.humanize
        lr_query = TransportOrder.includes(:cost_contributers).where("service_provider_id = ? AND type in (?) ",@current_company.id,['Lr','TripOrder']).where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)")
        lr_query = lr_query.where("transport_orders.dispatch_date BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
        if @shipper_id.present?
          lr_query = lr_query.where("transport_orders.shipper_id = ?",@shipper_id)
        end
      end

      if @type == MARKET_VEHICLE.humanize
        records = lr_query.select{|lr| lr.cost_contributers.present? && check_market(lr) }
      elsif @type == ATTACHED_VEHICLE.humanize
        records = lr_query.select{|lr| lr.cost_contributers.present? && !check_market(lr) }
      elsif @type == PROVIDED_VEHICLE.humanize
        pvo_query = AttachedVehicleOrder.includes(:cost_contributers).where(service_provider_id: @current_company.id).where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)")
        pvo_query = pvo_query.where("transport_orders.vehicle_arrived_at BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
        if @shipper_id.present?
          pvo_query = pvo_query.where("transport_orders.shipper_id = ?",@shipper_id)
        end
        records = pvo_query.select{|lr| lr.cost_contributers.present? }
      end
      records.each do |record|
        
        total_sell_price = record.try(:total_charge).round(2)
        total_buy_price = record.cost_contributers.map{|cc| cc.try(:cost_contributer).try(:total_charge).to_f * cc.try(:cost_percentage).to_f / 100}.sum.to_f.round(2)
        difference  = (total_sell_price - total_buy_price).to_f
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[SHIPPER_NAME]                 = record.try(:shipper).try(:name)
        record_obj[TYPE]                         = record.try(:type)
        record_obj[NUMBER]                       = @report_format == HTML_FORMAT ? record : record.is_a?(TripOrder) ? record.try(:manifest).try(:number) : record.is_a?(AttachedVehicleOrder) ? record.transport_order_reference : record.try(:number)
        record_obj[SERVICE]                      = record.is_a?(TripOrder) ? record.manifest.try(:service_option).try(:full_name) : record.service_name
        record_obj[DISPATCH_DATE]                = get_datetime(record.dispatch_date)
        record_obj[DELIVERY_DATE]                = record.delivered_at.present? ? get_datetime(record.delivered_at) : ''
        record_obj[TOTAL_REVENUES]               = number_to_currency(total_sell_price)
        record_obj[TOTAL_EXPENSES]               = @report_format == HTML_FORMAT ? [record.id, number_to_currency(total_buy_price)] : number_to_currency(total_buy_price)
        record_obj[DIFFERENCE_ON_TOTAL_CHARGE]   = number_to_currency(difference)
        record_obj[DIFFERENCE_PERCENTAGE]        = difference > 0.00 ? percentage_for(total_sell_price, difference.abs) : percentage_for(total_buy_price, difference.abs)
        record_obj[VEHICLE_NUMBER]               = record.is_a?(Lr) ? record.sec_tro_or_last_delivery_lane_manifest.try(:vehicle).try(:registration_number) : record.try(:vehicle_number)
        record_obj[VEHICLE_TYPE]                 = record.is_a?(Lr) ? record.sec_tro_or_last_delivery_lane_manifest.try(:vehicle).try(:truck_category_name) : record.try(:truck_category_name)
        record_obj[CONSIGNOR_CITY_STATE]         = "#{record.try(:consignor_city)} / #{record.try(:consignor_state)}"
        record_obj[CONSIGNEE_CITY_STATE]         = "#{record.try(:consignee_city)} / #{record.try(:consignee_state)}"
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

  def check_market(order)
    order_expenses = order.cost_contributers.reject{ |cc| cc.try(:cost_contributer).try(:attached_vehicle_id).present? }
    check = order_expenses.count > 0  ? true : false
  end


  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def list_of_attributes
    @list_of_attributes["start_date"] = @start_date
    @list_of_attributes["end_date"] = @end_date
    @list_of_attributes["report_format"] = CSV_FORMAT
    return @list_of_attributes
  end
  def find_percentage(price,cost)
    return 0 if price == 0
    percentage = "#{(((price-cost)/price)*100).to_f.round(2)} %"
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

end
