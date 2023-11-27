require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehiclePlReport
  include AdditionalCharges
  include VehiclePlReportHelper
  attr_accessor *VehiclePlReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  TYPE                        = 'type'
  VEHICLE                     = 'vehicle'
  TOTAL_TRIPS                 = 'total_trips'
  TOTAL_SALES                 = 'total_sales'
  TOTAL_EXPENSES              = 'total_expenses'
  OVERALL_PROFIT_LOSS         = 'overall_profit_loss'
  P_L_PERCENTAGE              = 'profit_and_loss_percentage'
  VEHICLE_TOTAL_KMS           = 'vehicle_total_kms'
  TOTAL_HSD_EXPENSES          = 'total_hsd_expenses'
  TOTAL_TOLL_EXPENSES         = 'total_toll_expenses'
  FREIGHT_EXPENSES            = 'freight_expenses'
  TOTAL_LOADING_EXPENSES      = 'total_loading_expenses'
  TOTAL_UNLOADING_EXPENSES    = 'total_unloading_expenses'
  TOTAL_OTHER_EXPENSES        = 'total_other_expenses'
  BALANCE_PAYABLE             = 'balance_payable'
  BALANCE_RECEIVABLE          = 'balance_receivable'
  ODO_METER_START             = 'odometer_start'
  ODO_METER_END               = 'odometer_end'

  REPORT_ATTRIBUTES   = [VEHICLE, TOTAL_TRIPS, TOTAL_SALES, TOTAL_EXPENSES,BALANCE_PAYABLE,BALANCE_RECEIVABLE, OVERALL_PROFIT_LOSS, P_L_PERCENTAGE, VEHICLE_TOTAL_KMS,ODO_METER_START, ODO_METER_END]

  DETAILED_ATTRIBUTES = [TOTAL_LOADING_EXPENSES,TOTAL_OTHER_EXPENSES,TOTAL_UNLOADING_EXPENSES,FREIGHT_EXPENSES,TOTAL_HSD_EXPENSES, TOTAL_TOLL_EXPENSES,VEHICLE, TOTAL_TRIPS, TOTAL_SALES,
                         TOTAL_EXPENSES,BALANCE_PAYABLE,BALANCE_RECEIVABLE, OVERALL_PROFIT_LOSS, P_L_PERCENTAGE, VEHICLE_TOTAL_KMS,ODO_METER_START, ODO_METER_END]
  
  TOTALABLE_ATTRIBUTES = [TOTAL_SALES, TOTAL_EXPENSES,BALANCE_PAYABLE,BALANCE_RECEIVABLE, OVERALL_PROFIT_LOSS, VEHICLE_TOTAL_KMS,FREIGHT_EXPENSES,TOTAL_HSD_EXPENSES, TOTAL_TOLL_EXPENSES,
                         TOTAL_LOADING_EXPENSES, TOTAL_UNLOADING_EXPENSES, TOTAL_OTHER_EXPENSES]

  

  def initialize(attributes, user)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = selected_columns
    @selected_columns = selected_columns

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
    log_time = " start #{Time.now}"

    transport_orders = []
    if vehicle_id.present? || @vehicle_number.blank?
      if VehiclePlReportForm::MARKET_VEHICLE == @type
        transport_orders = challans('unattached')
      elsif VehiclePlReportForm::ATTACHED_VEHICLE == @type
        transport_orders = attached_vehicle_orders + challans('attached')
      else
        transport_orders = attached_vehicle_orders + challans('both')
      end
    end
    orders = transport_orders.select{|tr| tr.automatic_charge_computation_required? }.group_by{|tr| tr.try(:vehicle_number)}

    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
    end
      orders.each do |vehicle,order|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[VEHICLE]                 = vehicle
        record_obj[TOTAL_TRIPS]             = order.count
        total_expenses =  order.sum{|ch| ch.try(:total_charge).to_f}.round(2)
        balance_payable =   order.sum{|ch| ch.try(:total_balance_payable).to_f}.round(2)
        total_sell_price = get_revenues(order)
        balance_receivable = get_balance_receiveble(order).to_f.round(2)
        overall_profit_loss = (total_sell_price-total_expenses).to_f.round(2)
        gain_percentage = overall_profit_loss > 0 ? percentage_for(total_sell_price, overall_profit_loss.abs) : 0.0
        loss_percentage = overall_profit_loss < 0 ? percentage_for(total_expenses, overall_profit_loss.abs) : 0.0
        profit_and_loss_percentage = gain_percentage.to_f > 0 ? "#{gain_percentage}" : "-#{loss_percentage}"

        hsd_expenses = order.map{|hsd| hsd.charge_for(TransportOrder::HSD_CHARGE[:description]).to_f}.sum.to_f.round(2)
        toll_expenses = order.map{|toll| toll.charge_for(TransportOrder::TOLL_CHARGE[:description]).to_f}.sum.to_f.round(2)
        freight_expenses = order.map{|fre| fre.charge_for(RatingRule::FREIGHT_CHARGE).to_f}.sum.to_f.round(2)
        loading_expenses = order.map{|lo| lo.charge_for(TransportOrder::LOADING_CHARGE[:description]).to_f}.sum.to_f.round(2)
        unloading_charges = order.map{|unloa| unloa.charge_for(TransportOrder::UNLOADING_CHARGE[:description]).to_f}.sum.to_f.round(2)

        record_obj[TOTAL_SALES]             = number_to_currency(total_sell_price)
        record_obj[TOTAL_EXPENSES]          = number_to_currency(total_expenses)
        record_obj[BALANCE_PAYABLE]         = number_to_currency(balance_payable)
        record_obj[BALANCE_RECEIVABLE]      = number_to_currency(balance_receivable)
        record_obj[OVERALL_PROFIT_LOSS]     = number_to_currency(overall_profit_loss)
        record_obj[P_L_PERCENTAGE]          = profit_and_loss_percentage
        record_obj[VEHICLE_TOTAL_KMS]       = order.map{|tr| tr.distance_ran.to_f}.sum.to_f.round(2)
        record_obj[TOTAL_HSD_EXPENSES]      = number_to_currency(hsd_expenses) if selected_columns.include?(TOTAL_HSD_EXPENSES)
        record_obj[TOTAL_TOLL_EXPENSES]     = number_to_currency(toll_expenses) if selected_columns.include?(TOTAL_TOLL_EXPENSES)
        record_obj[FREIGHT_EXPENSES]        = number_to_currency(freight_expenses) if selected_columns.include?(FREIGHT_EXPENSES)
        record_obj[TOTAL_LOADING_EXPENSES]  = number_to_currency(loading_expenses) if selected_columns.include?(TOTAL_LOADING_EXPENSES)
        record_obj[TOTAL_UNLOADING_EXPENSES] =  number_to_currency(unloading_charges) if selected_columns.include?(TOTAL_UNLOADING_EXPENSES)
        record_obj[TOTAL_OTHER_EXPENSES]    = number_to_currency(total_expenses-freight_expenses) if selected_columns.include?(TOTAL_OTHER_EXPENSES)
        record_obj[ODO_METER_START]         = order.select{|ch| ch.odometer_start.present? }.map{|ch| ch.odometer_start.to_f}.min
        record_obj[ODO_METER_END]           = order.select{|ch| ch.odometer_end.present? }.map{|ch| ch.odometer_end.to_f}.max
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
          
          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += (record_obj[totalable_column].is_a?(String) ? 
                                    record_obj[totalable_column].gsub(',','').to_f : record_obj[totalable_column].to_f) if total_record_obj.respond_to?("#{totalable_column}=") }
        end
      end
      if totalable_columns.present? && totalable_columns.size > 0
        totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = number_to_currency(total_record_obj[totalable_column]) if totalable_column.present? }
      end
      log_time "sort_report" do 
        sort_report(@record_array) unless @record_array.empty?
      end
      if totalable_columns.present? && totalable_columns.size > 0
        
      log_time =  "add_report_obj_for_selected_col_to_record_array total_record_obj"
        add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, @selected_columns)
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
