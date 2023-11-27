require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class TemperatureComplianceReport
  attr_accessor *TemperatureComplianceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :vendor_name, :selected_columns


  NUMBER                        = 'lr_or_vhc_no'
  CONSIGNMENT_WEIGHT            = 'weight'
  CONSIGNMENT_WEIGHT_MEASURE    = 'weight_uom'
  DISPATCH_DATE                 = 'dispatch_date'
  CONSIGNOR_NAME                = 'consignor_name'
  CONSIGNEE_NAME                = 'consignee_name'
  ALLOWABLE_EXCURSIO_MIN_TEMP   = 'minimum_temperature'
  ALLOWABLE_EXCURSIO_MAX_TEMP   = 'maximum_temperature'
  COMPLAINABLE                  = 'compliance'

  EVENT_DATE                    = 'event_date'
  EVENT_TYPE                    = 'event_type'
  EVENT_DESCRIPTION             = 'event_notes'
  EVENT_TEMPERATURE             = 'event_temperature'

  SELECTED_ATTRIBUTES           = [NUMBER, CONSIGNMENT_WEIGHT, CONSIGNMENT_WEIGHT_MEASURE, DISPATCH_DATE, CONSIGNOR_NAME, CONSIGNEE_NAME, ALLOWABLE_EXCURSIO_MIN_TEMP, ALLOWABLE_EXCURSIO_MAX_TEMP, 
                                  COMPLAINABLE]

  ALL_ATTRIBUTES                = [NUMBER, CONSIGNMENT_WEIGHT, CONSIGNMENT_WEIGHT_MEASURE, DISPATCH_DATE, CONSIGNOR_NAME, CONSIGNEE_NAME, ALLOWABLE_EXCURSIO_MIN_TEMP, ALLOWABLE_EXCURSIO_MAX_TEMP, 
                                  COMPLAINABLE, EVENT_DATE, EVENT_TYPE, EVENT_DESCRIPTION, EVENT_TEMPERATURE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = @summary_view_type == TemperatureComplianceReportForm::DETAILS ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
    @ordered_keys =  @summary_view_type == TemperatureComplianceReportForm::DETAILS ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    @current_user = user
    @current_company = user.employed_by

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report
    @transport_orders = []
    conditions = "service_provider_id = ? and state = ? and type = ?"
    values = [@current_company.id, TransportOrder::DELIVERED, Lr.to_s]

    conditions << " AND (dispatch_date BETWEEN ? AND ?)"
    values << @start_date
    values << @end_date_plus_one

    if @shipper_id.present?
      conditions << " AND shipper_id = ?"
      values << @shipper_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    transport_orders = TransportOrder.where(*cond_array).order('id ASC').all

    @my_logger.info "############ TransportOrder size: #{transport_orders.size}"
    @my_logger.info "############ Selected TransportOrders: #{transport_orders.map { |c| c.id}.inspect}"

    transport_orders = transport_orders.select{ |lr| lr.all_events(@current_user).map(&:temperature).compact.max.present? }

    if @summary_complain_type == TemperatureComplianceReportForm::COMPLAINED
      transport_orders = transport_orders.select{ |lr| lr.all_events(@current_user).map(&:temperature).compact.max.to_f.between?(lr.contents.first.product.min_temperature.to_f, lr.contents.first.product.max_temperature.to_f) == true}
    elsif @summary_complain_type == TemperatureComplianceReportForm::NOT_COMPLAINED
      transport_orders = transport_orders.select{ |lr| lr.all_events(@current_user).map(&:temperature).compact.max.to_f.between?(lr.contents.first.product.min_temperature.to_f, lr.contents.first.product.max_temperature.to_f) == false}
    end

    @record_array = []
    transport_orders.each do |c|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      if @summary_view_type == TemperatureComplianceReportForm::SUMMARY

        record_obj[NUMBER]                      = c.number
        record_obj[CONSIGNMENT_WEIGHT]          = c.weight
        record_obj[CONSIGNMENT_WEIGHT_MEASURE]  = c.weight_measure
        record_obj[CONSIGNOR_NAME]              = c.consignor_display_name
        record_obj[CONSIGNEE_NAME]              = c.consignee_display_name
        record_obj[ALLOWABLE_EXCURSIO_MIN_TEMP] = c.contents.last.product.min_temperature
        record_obj[ALLOWABLE_EXCURSIO_MAX_TEMP] = c.contents.last.product.max_temperature
        record_obj[DISPATCH_DATE]               = get_date(c.dispatch_date)
        record_obj[COMPLAINABLE]                = c.all_events(@current_user).map(&:temperature).compact.max.to_f.between?(c.contents.first.product.min_temperature.to_f, c.contents.first.product.max_temperature.to_f) ? 'Yes' : 'No'

        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)

      elsif @summary_view_type == TemperatureComplianceReportForm::DETAILS

        c.all_events(@current_user).select{|e| e.temperature.present? }.each do |e|

          record_obj[NUMBER]                      = c.number
          record_obj[CONSIGNMENT_WEIGHT]          = c.weight
          record_obj[CONSIGNMENT_WEIGHT_MEASURE]  = c.weight_measure
          record_obj[CONSIGNOR_NAME]              = c.consignor_display_name
          record_obj[CONSIGNEE_NAME]              = c.consignee_display_name
          record_obj[ALLOWABLE_EXCURSIO_MIN_TEMP] = c.contents.last.product.min_temperature
          record_obj[ALLOWABLE_EXCURSIO_MAX_TEMP] = c.contents.last.product.max_temperature
          record_obj[DISPATCH_DATE]               = get_date(c.dispatch_date)
          record_obj[COMPLAINABLE]                = e.try(:temperature).to_f.between?(c.contents.first.product.min_temperature.to_f, c.contents.first.product.max_temperature.to_f) ? 'Yes' : 'No'
          record_obj[EVENT_DATE]                  = get_datetime(e.occurred_at)
          record_obj[EVENT_TYPE]                  = e.event_type
          record_obj[EVENT_DESCRIPTION]           = e.description
          record_obj[EVENT_TEMPERATURE]           = e.show_temperature

          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
        end
      end      
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

end
