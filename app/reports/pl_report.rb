require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class PlReport
  include AdditionalCharges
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
  FREIGHT_CHARGE              = 'freight_expenses'
  TOTAL_OTHER_EXPENSES        = 'total_other_expenses'

  REPORT_ATTRIBUTES   = [TYPE, TOTAL_REVENUES, TOTAL_EXPENSES, OVERALL_PROFIT_LOSS, P_L_PERCENTAGE,FREIGHT_CHARGE,TOTAL_OTHER_EXPENSES]

  TOTALABLE_ATTRIBUTES   = [TOTAL_REVENUES, TOTAL_EXPENSES, OVERALL_PROFIT_LOSS,FREIGHT_CHARGE,TOTAL_OTHER_EXPENSES]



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
    @selected_columns = selected_columns
    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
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
      pvo_query = AttachedVehicleOrder.includes(:cost_contributers).where(service_provider_id: @current_company.id).where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)")
      pvo_query = pvo_query.where("transport_orders.vehicle_arrived_at BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
      if @shipper_id.present?
        pvo_query = pvo_query.where("transport_orders.shipper_id = ?",@shipper_id)
      end

      lr_query = TransportOrder.includes(:cost_contributers).where("service_provider_id = ? AND type in (?) ",@current_company.id,[Lr.to_s,TripOrder.to_s]).where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)")
      lr_query = lr_query.where("transport_orders.dispatch_date BETWEEN ? AND ?", @start_date.beginning_of_day, @end_date.end_of_day)
      if @shipper_id.present?
        lr_query = lr_query.where("transport_orders.shipper_id = ?",@shipper_id)
      end

      total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
    end
      
      types.each do |type|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        record_obj[TYPE]                 = type.humanize
      if type == PROVIDED_VEHICLE
        pvo_query = pvo_query.select{ |pvo| pvo.cost_contributers.present? }
        total_expenses =  pvo_query.map{|pvo| pvo.cost_contributers.map{|cc| (cc.try(:cost_contributer).try(:total_charge).to_f * cc.try(:cost_percentage).to_f)/100 }.sum}.sum.to_f.round(2)
        total_revenues = pvo_query.map{|pvo| pvo.try(:total_charge)}.sum.to_f.round(2)
        freight_charge = pvo_query.map{|pvo| pvo.cost_contributers.map{|fre| (fre.cost_contributer.charge_for(RatingRule::FREIGHT_CHARGE).to_f * fre.try(:cost_percentage).to_f)/100 }.sum }.sum.to_f
      elsif type == MARKET_VEHICLE
        lrs = lr_query.select{|lr| lr.cost_contributers.present? && check_market(lr) }
        total_expenses = lrs.map{|lr| lr.cost_contributers.map{|cc| (cc.try(:cost_contributer).try(:total_charge).to_f * cc.try(:cost_percentage).to_f)/100}.sum }.sum.to_f.round(2)
        total_revenues = lrs.map{|lr| lr.try(:total_charge) }.sum.to_f.round(2)
        freight_charge = lrs.map{|lr| lr.cost_contributers.map{|fre| (fre.cost_contributer.charge_for(RatingRule::FREIGHT_CHARGE).to_f * fre.try(:cost_percentage).to_f)/100}.sum }.sum.to_f
      else
        lrs = lr_query.select{|lr| lr.cost_contributers.present? && !check_market(lr) }
        total_expenses =  lrs.map{|lr| lr.cost_contributers.map{|cc| (cc.try(:cost_contributer).try(:total_charge).to_f * cc.try(:cost_percentage).to_f)/100 }.sum }.sum.to_f.round(2)
        total_revenues =  lrs.map{|lr| lr.try(:total_charge) }.sum.to_f.round(2)
        freight_charge = lrs.map{|lr| lr.cost_contributers.map{|fre| (fre.cost_contributer.charge_for(RatingRule::FREIGHT_CHARGE).to_f * fre.try(:cost_percentage).to_f)/100 }.sum }.sum.to_f
      end
        overall_profit_loss = (total_revenues-total_expenses).to_f.round(2)
        gain_percentage = overall_profit_loss > 0 ? percentage_for(total_revenues, overall_profit_loss.abs) : 0.0
        loss_percentage = overall_profit_loss < 0 ? percentage_for(total_expenses, overall_profit_loss.abs) : 0.0
        profit_and_loss_percentage = gain_percentage.to_f > 0 ? "#{gain_percentage}" : "-#{loss_percentage}"
        record_obj[TOTAL_REVENUES]          = number_to_currency(total_revenues)
        record_obj[TOTAL_EXPENSES]          = number_to_currency(total_expenses)
        record_obj[OVERALL_PROFIT_LOSS]     = number_to_currency(overall_profit_loss)
        record_obj[P_L_PERCENTAGE]          = profit_and_loss_percentage
        record_obj[FREIGHT_CHARGE]          = number_to_currency(freight_charge)
        record_obj[TOTAL_OTHER_EXPENSES]    = number_to_currency(total_expenses-freight_charge)
        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
        
        if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += (record_obj[totalable_column].is_a?(String) ? 
                                    record_obj[totalable_column].gsub(',','').to_f : record_obj[totalable_column].to_f) if total_record_obj.respond_to?("#{totalable_column}=") }
        end

      end

      if totalable_columns.present? && totalable_columns.size > 0
        totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = number_to_currency(total_record_obj[totalable_column]) if totalable_column.present? }
      end
      
      sort_report(@record_array) unless @record_array.empty?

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

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

end
