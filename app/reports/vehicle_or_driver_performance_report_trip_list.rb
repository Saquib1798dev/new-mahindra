require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehicleOrDriverPerformanceReportTripList
  attr_accessor *VehicleOrDriverPerformanceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  MANIFEST_NO                   = 'trip_number'
  VEHICLE_NUMBER                = 'vehicle_number'
  TRUCK_CATEGORY                = 'vehicle_type'
  DRIVER_NAME                   = 'driver_name'
  SERVICE_PROVIDER              = 'service_provider'
  LANE_NAME                     = 'lane_name'
  MANIFEST_DATE                 = 'trip_date'
  MANIFEST_STATUS               = 'trip_status'
  MANIFEST_ODOMETER_DISTANCE    = 'odometer_distance_of_trips'
  MANIFEST_GPS_DISTANCE         = 'gps_distance_of_trips'
  MANIFEST_DISTANCE_VARIANCE    = 'distance_variance'
  DRIVER_ID                     = 'driver_id'

  ALL_ATTRIBUTES                = [MANIFEST_NO, VEHICLE_NUMBER, TRUCK_CATEGORY, DRIVER_NAME,DRIVER_ID , SERVICE_PROVIDER, LANE_NAME, MANIFEST_DATE, MANIFEST_STATUS, MANIFEST_ODOMETER_DISTANCE,MANIFEST_GPS_DISTANCE,MANIFEST_DISTANCE_VARIANCE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = ALL_ATTRIBUTES      
    @ordered_keys = ALL_ATTRIBUTES

    @current_company = user.employed_by
    @list_of_attributes = attributes
    @date_range_type = "date_range"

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

    if @basic_summary_by == VehicleOrDriverPerformanceReportForm::VEHICLE
      if @vehicle_number.present?
        conditions << " AND exists (select '1' from vehicles where id = vehicle_id AND registration_number = ?)"
        values << @vehicle_number
      else
        conditions << " AND vehicle_id is null"
      end
    elsif @basic_summary_by == VehicleOrDriverPerformanceReportForm::DRIVER
      if @driver_id.present?
        conditions << " AND driver1_id = ?"
        values << @driver_id
      else
        conditions << " AND driver1_id is null"
      end
    else

      if @vehicle_number.present?
        conditions << " AND exists (select '1' from vehicles where id = vehicle_id AND registration_number = ?)"
        values << @vehicle_number
      end

      if @driver_name.present?
        conditions << " AND exists (select '1' from drivers where id = driver1_id AND name = ?)"
        values << @driver_name
      end
    end

    if @only_attached_vehicle == 'true'
      conditions << " AND attached_vehicle_order_id is not null"
    end

    conditions << " AND exists (select '1' from manifests, requests where requests.id = transport_orders.request_id and requestable_id = manifests.id  and requestable_type = 'Manifest')"
    cond_array = [] << conditions
    cond_array = cond_array + values

    @transport_orders = TransportOrder.where(*cond_array).all
    @cond_array = cond_array

    @record_array = []
    @transport_orders.each do |to|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      record_obj[VEHICLE_NUMBER]      = to.vehicle_number
      record_obj[TRUCK_CATEGORY]      = to.truck_category.try(:name)
      record_obj[DRIVER_NAME]         = to.driver_name
      record_obj[DRIVER_ID]           = to.driver1_id
      record_obj[SERVICE_PROVIDER]    = to.service_provider_name

      if to.requestable.present?

        m = to.requestable
        record_obj[MANIFEST_NO]                 = m.try(:number)
        record_obj[LANE_NAME]                   = m.try(:lane).try(:name)
        record_obj[MANIFEST_DATE]               = get_date(m.try(:manifest_date))
        record_obj[MANIFEST_STATUS]             = m.status
        record_obj[MANIFEST_ODOMETER_DISTANCE]  = to.actual_distance.to_f.round(2)
        record_obj[MANIFEST_GPS_DISTANCE]       = to.transport_order_extension.try(:gps_distance).to_f.round(2)

        max_dist     = [record_obj[MANIFEST_ODOMETER_DISTANCE].to_f, record_obj[MANIFEST_GPS_DISTANCE].to_f].max
        dist_percent = ((record_obj[MANIFEST_ODOMETER_DISTANCE] - record_obj[MANIFEST_GPS_DISTANCE]).abs / max_dist ) * 100 if (max_dist > 0)

        record_obj[MANIFEST_DISTANCE_VARIANCE] = "#{dist_percent.to_f.round(2)} %"

      end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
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

  def criterias_header
    criterias =['','','','']

    if @date_type.present?
      criterias.push 'DATE RANGE ='
      criterias.push "FROM #{get_date_for_criteria(@start_date)} TO #{get_date_for_criteria(@end_date)} ( #{@date_type.titleize} )"
      criterias.push ''
    end
      
    criterias.push 'Summary By ='
    criterias.push @basic_summary_by.titleize
    criterias.push ''

    if @vehicle_number.present?
      criterias.push 'Vehicle Number ='
      criterias.push @vehicle_number
      criterias.push ''
    end

    if @driver_name.present?
      criterias.push 'Driver Name ='
      criterias.push @driver_name.titleize
      criterias.push ''
    end

    if @service_provider_id.present?
      criterias.push 'Service Provider ='
      criterias.push  Company.find(@service_provider_id.to_i).try(:name)
      criterias.push ''
    end

    if @origin_facility_id.present?
      criterias.push 'Origin Facility ='
      criterias.push Facility.find(@origin_facility_id.to_i).try(:name)
      criterias.push ''
    end

    if @origin_city.present?
      criterias.push 'Origin City ='
      criterias.push @origin_city.titleize
      criterias.push ''
    end

    if @origin_state.present?
      criterias.push 'Origin State ='
      criterias.push @origin_state.titleize
      criterias.push ''
    end

    if @destination_facility_id.present?
      criterias.push 'Destination Facility ='
      criterias.push Facility.find(@destination_facility_id.to_i).try(:name)
      criterias.push ''
    end

    if @destination_city.present?
      criterias.push 'Destination City ='
      criterias.push @destination_city.titleize
      criterias.push ''
    end

    if @destination_state.present?
      criterias.push 'Destination State ='
      criterias.push @destination_state.titleize
      criterias.push ''
    end

    if @only_attached_vehicle == 'true'
      criterias.push 'Only Attached Vehicle'
      criterias.push ''
    end
    criterias
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.split('_').map(&:capitalize).join(' ')})
    #############
    return @record_array
  end

end
