require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class MonthlyTargetReport
  attr_accessor *MonthlyTargetReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys


  FACILITY                          = 'facility'
  REVENUE_TARGET                    = 'monthly_revenue_target'
  REVENUE_ACHIEVED_TODATE           = 'revenue_achieved_to_date'
  REVENUE_SHORTFALL                 = 'revenue_shortfall'
  REVENUE_AVG_CALL_RATE             = 'revenue_avg_calling_rate'
  TONNAGE_TARGET                    = 'monthly_tonnage_target'
  TONNAGE_ACHIEVED_TODATE           = 'tonnage_achieved_to_date'
  TONNAGE_SHORTFALL                 = 'tonnage_shortfall'
  TONNAGE_AVG_CALL_RATE             = 'tonnage_avg_calling_rate'


  REVENUE_ATTRIBUTES = [REVENUE_TARGET, REVENUE_ACHIEVED_TODATE, REVENUE_SHORTFALL, REVENUE_AVG_CALL_RATE]
  TONNAGE_ATTRIBUTES = [TONNAGE_TARGET, TONNAGE_ACHIEVED_TODATE, TONNAGE_SHORTFALL, TONNAGE_AVG_CALL_RATE]
  REPORT_ATTRIBUTES   = [FACILITY] + REVENUE_ATTRIBUTES +  TONNAGE_ATTRIBUTES

  ## for sorting
  DATE_ATTRIBUTES     = []
  TIME_ATTRIBUTES     = []
  NUMERIC_ATTRIBUTES  = [REVENUE_TARGET, REVENUE_ACHIEVED_TODATE, REVENUE_SHORTFALL, REVENUE_AVG_CALL_RATE, TONNAGE_TARGET, TONNAGE_ACHIEVED_TODATE, TONNAGE_SHORTFALL, TONNAGE_AVG_CALL_RATE]



  def initialize(attributes, user_location=nil)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @add_revenue = true if [MonthlyTargetReportForm::BOTH, MonthlyTargetReportForm::REVENUE].include?(revenue_or_tonnage)
    @add_tonnage = true if [MonthlyTargetReportForm::BOTH, MonthlyTargetReportForm::TONNAGE].include?(revenue_or_tonnage)

    today = Date.current
    _year = @year.to_i
    _month = @month.to_i

    @start_date         = Date.new(_year, _month, 1)
    @end_date_plus_one  = Date.new(_year, _month, 1) + 1.months
    @end_date_plus_one  = today + 1.day if @end_date_plus_one > today

    @ordered_keys = REPORT_ATTRIBUTES
    self.selected_columns = [FACILITY] 
    self.selected_columns += REVENUE_ATTRIBUTES if @add_revenue
    self.selected_columns += TONNAGE_ATTRIBUTES if @add_tonnage


    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    log_time "########## for facility id #{facility_id}"
    log_time "########## for month #{year}-#{month}"
    log_time "########## for revenue_or_tonnage #{revenue_or_tonnage}"
    log_time "initializtion done, prepare report now"
    prepare_report
    log_time "REPORT Preparation complete"
  end

  def prepare_report
    @record_array = []
    return @record_array unless @current_company = Company.find_by_id(current_company_id)

    @facility = @current_company.facilities.find_by_id(facility_id) if facility_id.present? 
    facilities = facility_id.present? ? [@facility] : @current_company.facilities.select(&:is_ship_from_address)
    facilities.compact.each do |facility|
      total_revenue = 0.0
      total_tonnage = 0.0
      TransportOrder.where(*condition_for_consignments(facility)).find_each do |c|
        total_revenue += c.total_charge.to_f
        total_tonnage += c.weight_in_tonnes.to_f
      end

      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[FACILITY] = facility.print_name


      target = facility.monthly_target_for(@start_date.year, @start_date.month)
      revenue_target = target.try(:revenue).to_f
      tonnage_target = target.try(:tonnage).to_f
      working_days_left = facility.working_days_left_in_month(@start_date.year, @start_date.month)

      if @add_revenue
        record_obj[REVENUE_TARGET] = revenue_target.round(2)
        record_obj[REVENUE_ACHIEVED_TODATE] = total_revenue.round(2)
        record_obj[REVENUE_SHORTFALL] = revenue_target > 0.0 ? (record_obj[REVENUE_TARGET] - record_obj[REVENUE_ACHIEVED_TODATE] ).round(2): 0.0
        record_obj[REVENUE_AVG_CALL_RATE] = (working_days_left > 0) ? (record_obj[REVENUE_SHORTFALL]/working_days_left).round(2) : 0.0
      end

      if @add_tonnage
        record_obj[TONNAGE_TARGET] = tonnage_target.round(2)
        record_obj[TONNAGE_ACHIEVED_TODATE] = total_tonnage.round(2)
        record_obj[TONNAGE_SHORTFALL] = tonnage_target > 0.0 ? (record_obj[TONNAGE_TARGET] - record_obj[TONNAGE_ACHIEVED_TODATE] ).round(2): 0.0
        record_obj[TONNAGE_AVG_CALL_RATE] = (working_days_left > 0) ? (record_obj[TONNAGE_SHORTFALL]/working_days_left).round(2) : 0.0
      end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end

    self.sort_1_column, self.sort_1_order = FACILITY, :asc
    sort_report(@record_array) unless @record_array.empty?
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
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def log_time(str)
    #memory_usage = 'RAM USAGE: ' + `pmap #{Process.pid} | tail -1`[10,40].strip
    @my_logger.info "########### #{str}"
  end

  def facility_name
    @facility.print_name if @facility
  end

  def display_month
    TranstechHelper.display_month(@start_date.year, @start_date.month)
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  private

  def condition_for_consignments(facility)
    conditions = "type != ? AND not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id )"
    conditions <<" AND service_provider_id = ? AND state != ? AND serving_facility_at_origin_id = ?"
    values = [Challan.to_s, @current_company.id, TransportOrder::CANCELED, facility.try(:id)]

    if @date_type == MonthlyTargetReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == MonthlyTargetReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    cond_array = [] << conditions
    cond_array = cond_array + values
  end

end
