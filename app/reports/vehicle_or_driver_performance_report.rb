require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehicleOrDriverPerformanceReport
  attr_accessor *VehicleOrDriverPerformanceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  VEHICLE_NUMBER                = 'vehicle_number'
  DRIVER_NAME                   = 'driver_name'
  NUMBER_OF_TRIPS               = 'number_of_trips'
  TOTAL_ODOMETER_DISTANCE       = 'total_odometer_distance'
  TOTAL_GPS_DISTANCE            = 'total_gps_distance'
  DISTANCE_VARIANCE             = 'distance_variance'
  DRIVER_ID                     = 'driver_id'

  ALL_ATTRIBUTES                = [VEHICLE_NUMBER, DRIVER_ID, DRIVER_NAME,NUMBER_OF_TRIPS, TOTAL_ODOMETER_DISTANCE, TOTAL_GPS_DISTANCE, DISTANCE_VARIANCE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = ALL_ATTRIBUTES

    if @basic_summary_by == VehicleOrDriverPerformanceReportForm::VEHICLE
      @selected_columns -= %w{driver_name}
      @selected_columns -= %w{driver_id}
    elsif @basic_summary_by == VehicleOrDriverPerformanceReportForm::DRIVER
      @selected_columns -= %w{vehicle_number}
    end
      
    @ordered_keys = ALL_ATTRIBUTES

    @current_company = user.employed_by
    @list_of_attributes = attributes

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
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
    @transport_orders = {}
    conditions = "shipper_id = ? and type = ? "
    values = [@current_company.id, Challan.to_s]

    conditions << " AND (dispatch_date BETWEEN ? AND ?)"
    values << @start_date.midnight
    values << @end_date_plus_one.midnight

    if @service_provider_id.present?
      conditions << " AND service_provider_id = ?"
      values << @service_provider_id
    end

    if @origin_facility_id.present?
      conditions << " AND (consignor_address_id in (?) or serving_facility_at_origin_id = ?)"
      fac_id = Facility.where(inventory_facility_id: @origin_facility_id).map(&:id).push @origin_facility_id
      values << fac_id.uniq
      values << @origin_facility_id
    elsif @origin_city.present? && @origin_state.present?
      conditions << " AND (consignor_city = ? or consignor_state = ?)"
      values << @origin_city
      values << @origin_state
    end

    if @destination_facility_id.present?
      conditions << " AND (consignee_address_id in (?) or serving_facility_at_destination_id = ?)"
      fac_id = Facility.where(inventory_facility_id: @destination_facility_id).map(&:id).push @destination_facility_id
      values << fac_id.uniq
      values << @destination_facility_id
    elsif @destination_city.present? && @destination_state.present?
      conditions << " AND (consignee_city = ? or consignee_state = ?)"
      values << @destination_city
      values << @destination_state
    end

    if @vehicle_number.present?
      conditions << " AND exists (select '1' from vehicles where id = vehicle_id AND registration_number = ?)"
      values << @vehicle_number
    end

    if @driver_id.present?
      conditions << " AND driver1_id = ?"
      values << @driver_id
    end

    if @only_attached_vehicle == 'true'
      conditions << " AND attached_vehicle_order_id is not null"
    end

    conditions << " AND exists (select '1' from manifests, requests where requests.id = transport_orders.request_id and requestable_id = manifests.id  and requestable_type = 'Manifest')"
    cond_array = [] << conditions
    cond_array = cond_array + values

    transport_orders = TransportOrder.where(*cond_array).preload(:vehicle, :driver1)

    if @basic_summary_by == VehicleOrDriverPerformanceReportForm::VEHICLE
      transport_orders = transport_orders.group_by(&:vehicle_number)
    elsif @basic_summary_by == VehicleOrDriverPerformanceReportForm::DRIVER
      transport_orders = transport_orders.group_by(&:driver1_id)
    else
      transport_orders = transport_orders.group_by {|to| [to.vehicle_number, to.driver_name] }
    end
      @transport_orders = transport_orders

    @record_array = []
    transport_orders.each do |k, v|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      if @basic_summary_by == VehicleOrDriverPerformanceReportForm::VEHICLE
        record_obj[VEHICLE_NUMBER]          = k
      elsif @basic_summary_by == VehicleOrDriverPerformanceReportForm::DRIVER
        record_obj[DRIVER_NAME]             = v.last.driver_name
        record_obj[DRIVER_ID]               = k
      else
        record_obj[VEHICLE_NUMBER]          = k.first
        record_obj[DRIVER_NAME]             = k.last
        record_obj[DRIVER_ID]               = v.last.driver1_id
      end
      record_obj[NUMBER_OF_TRIPS]         = v.count
      record_obj[TOTAL_ODOMETER_DISTANCE] = v.map{|ch| ch.actual_distance}.sum.to_f.round(2)
      record_obj[TOTAL_GPS_DISTANCE]      = v.map{|ch| ch.transport_order_extension.try(:gps_distance).to_f}.sum.to_f

      max_distance     = [record_obj[TOTAL_ODOMETER_DISTANCE].to_f, record_obj[TOTAL_GPS_DISTANCE].to_f].max
      distance_percent = ((record_obj[TOTAL_ODOMETER_DISTANCE] - record_obj[TOTAL_GPS_DISTANCE]).abs / max_distance ) * 100 if (max_distance > 0)

      record_obj[DISTANCE_VARIANCE] = "#{distance_percent.to_f.round(2)} %"

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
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

  def list_of_attributes
    @list_of_attributes
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.split('_').map(&:capitalize).join(' ')})
    #############
    return @record_array
  end

end
