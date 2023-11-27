require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class TripMonitoringReportTripList
  attr_accessor *TripMonitoringReportForm::ATTRIBUTES
  attr_reader   :criteria, :lists, :record_array, :ordered_keys, :selected_columns

  TRIP_NUMBER             = 'trip_number'
  TRIP_STATUS             = 'trip_status'
  TRIP_NOTES              = 'trip_notes'
  LANE_NAME               = 'lane_name'
  NUMBER_OF_CONSIGNMENTS  = 'number_of_consignments'
  FIRST_DISPATCH_DATE     = 'dispatch_date'
  LAST_EVENT_AT           = 'last_event_at'
  LAST_EVENT_TYPE         = 'last_event_type'
  LAST_EVENT_DESCRIPTION  = 'last_event_description'
  VEHICLE_NUMBER          = 'vehicle_number'
  TRUCK_CATEGORY          = 'vehicle_type'
  DRIVER_NAME             = 'driver_name'
  DRIVER_MOBILE_NUMBER    = 'driver_mobile_number'
  ORIGIN                  = 'origin'
  DESTINATION             = 'destination'
  SERVICE_OPTION          = 'service_option'
  CUSTOMER_TRIP_REFERENCE = 'customer_trip_reference'
  GPS_DEVICE_ID           = 'gps_device_id'
  GPS_VENDOR              = 'gps_vendor'
  SERVICE_PROVIDER_NAME   = 'service_provider_name'


  SELECTED_ATTRIBUTES =[TRIP_NUMBER, TRIP_STATUS, TRIP_NOTES, LANE_NAME, NUMBER_OF_CONSIGNMENTS, FIRST_DISPATCH_DATE,
                        VEHICLE_NUMBER, TRUCK_CATEGORY, DRIVER_NAME, DRIVER_MOBILE_NUMBER,
                        LAST_EVENT_AT, LAST_EVENT_TYPE, LAST_EVENT_DESCRIPTION,
                        ORIGIN, DESTINATION, SERVICE_OPTION, CUSTOMER_TRIP_REFERENCE,
                        GPS_DEVICE_ID, GPS_VENDOR, SERVICE_PROVIDER_NAME]

  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns =  SELECTED_ATTRIBUTES
    @ordered_keys = SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############
    
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @current_user = user
    @company = user.employed_by
    @date = Date.current
    @list_of_attributes = attributes
    @current_location = @current_location.present? ? @current_location.to_i : @current_location
    @date_difference = @date_difference.present? ? @date_difference.to_i : @date_difference
    @service_provider_id = @service_provider_id.present? ? @service_provider_id.to_i : @service_provider_id

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
  end

  def prepare_report   
    @record_array = []

    query = Manifest.where(status: 'active')
    query = query.where('manifests.service_provider_id = ? and first_dispatch_date BETWEEN ? and ?', @company.id, @start_date.midnight, @end_date_plus_one.midnight)


    if @is_pickup_lane.to_s == 'true' || @is_line_haul_lane.to_s == 'true' || @is_delivery_lane.to_s == 'true'
      lane_types = []
      lane_types << "coordinate_pairs.is_pickup_lane = true" if @is_pickup_lane.to_s == 'true'
      lane_types << "coordinate_pairs.is_line_haul_lane = true" if @is_line_haul_lane.to_s == 'true'
      lane_types << "coordinate_pairs.is_delivery_lane = true" if @is_delivery_lane.to_s == 'true'
      lane_str = lane_types.map { |type| "#{type}" }.join(' or ')
      query = query.joins(:lane).where(lane_str)
    end

    if @date_difference.present?
      query = case
                when @date_difference == 0 then query.where("last_event_at is null or DATE(last_event_at) = ?", @date.to_date)
                when @date_difference == 1 then query.where("DATE(last_event_at) = ?", (@date - 1).to_date)
                when @date_difference == 2 then query.where("DATE(last_event_at) = ?", (@date - 2).to_date)
                when @date_difference == 3 then query.where("DATE(last_event_at) = ?", (@date - 3).to_date)
                when @date_difference == 4 then query.where("DATE(last_event_at) = ?", (@date - 4).to_date)
                when @date_difference == 5 then query.where("DATE(last_event_at) = ?", (@date - 5).to_date)
                when @date_difference == 6 then query.where("DATE(last_event_at) < ?", (@date - 5).to_date)
                when @date_difference == 7 then query.where("last_event_at is null or DATE(last_event_at) <= ?", @date.to_date)
              end
    end

    batch_counter = 1
    relations_to_preload = [{lane: [:lane_addnl_attrs, :origin_coordinate, :destination_coordinate]}]

    challan_preload_hash = [{provided_service_option: {service_option: :service}}, {transport_order_extension: {gps_device: :service_provider}}, :service_provider]
    relations_to_preload.push(from_challan: challan_preload_hash)
    relations_to_preload.push(procurement_request: {transport_orders: challan_preload_hash})

    relations_to_preload.push(secondary_transport_orders: [:vehicle, :driver1, :driver2])
    relations_to_preload.push(:truck_category)

    log_time "Processing Batches" do
      manifest_ids = query.pluck(:id).sort
      manifest_ids.each_slice(400) do |batch|
        log_time "Processing Batch #{batch_counter}" do
          batch_counter = batch_counter + 1
          @manifests = Manifest.where(id: batch).preload(relations_to_preload).all
          @manifests = filter_by_facility(@manifests)
          @manifest_lrs_count = ManifestLr.where(manifest_id: @manifests).where(status: ManifestLr::ACTIVE_STATUS_LIST).group(:manifest_id).count

          if @service_provider_id.present?
            @manifests = @manifests.select { |m| m.challan.try(:service_provider_id) == @service_provider_id }
          end

          @manifests.each do |m|
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

            record_obj[TRIP_NUMBER]             = @report_format == HTML_FORMAT ? [m.id, m.number] : m.number
            record_obj[TRIP_STATUS]             = m.status
            record_obj[TRIP_NOTES]              = m.notes
            record_obj[LANE_NAME]               = m.lane.try(:name)
            record_obj[NUMBER_OF_CONSIGNMENTS]  = @manifest_lrs_count[m.id].to_i
            record_obj[FIRST_DISPATCH_DATE]     = get_date(m.try(:first_dispatch_date))
            record_obj[LAST_EVENT_AT]           = get_datetime(m.try(:last_event_at))
            record_obj[LAST_EVENT_TYPE]         = m.last_event_type
            record_obj[LAST_EVENT_DESCRIPTION]  = m.last_event_description
            record_obj[VEHICLE_NUMBER]          = m.vehicle_number
            record_obj[TRUCK_CATEGORY]          = m.truck_category.try(:name)
            record_obj[DRIVER_NAME]             = m.challan.try(:driver_name)
            record_obj[DRIVER_MOBILE_NUMBER]    = m.challan.try(:driver_mobile_number)
            record_obj[ORIGIN]                  = m.challan.try(:consignor_city_and_state)
            record_obj[DESTINATION]             = m.challan.try(:consignee_city_and_state)
	    record_obj[SERVICE_OPTION]          = m.challan.is_a?(Lr) ? m.challan.try(:provided_service_option).try(:name) : m.challan.try(:service_option)
            record_obj[CUSTOMER_TRIP_REFERENCE] = m.reference_number
            record_obj[GPS_DEVICE_ID]           = m.challan.try(:gps_identifier)
            record_obj[GPS_VENDOR]              = m.challan.try(:gps_service_provider_name)
            record_obj[SERVICE_PROVIDER_NAME]   = m.challan.try(:service_provider_name)

            add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
          end
        end
      end
    end
  end

  def filter_by_facility(query)
    return query if query.blank? || @current_location.blank?

    manifests = []
    query.each do |m|
      lane = m.lane
      case
        when lane.is_delivery_lane? && all_facility_id.include?(lane.origin_facility_id) then manifests.push(m)
        when lane.is_pickup_lane? && all_facility_id.include?(lane.destination_facility_id) then manifests.push(m)
        when lane.is_line_haul_lane? && (m.next_planned_stop.try(:facility_id) == @current_location) then manifests.push(m)
      end
    end
    manifests.uniq
  end

  def all_facility_id
    @all_facility_id ||= (Facility.where("inventory_facility_id in (?)", @current_location).map(&:id).map(&:to_i) + [@current_location]).uniq.compact
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def criterias_header
    criterias =['','','','']
    if @current_location.present?
      criterias.push 'LOCATION'
      criterias.push Facility.find(@current_location).try(:name)
      criterias.push ''
    end
    if @service_provider_id.present?
      criterias.push 'TRANSPROTER / BA'
      criterias.push Company.find(@service_provider_id).try(:name)
      criterias.push ''
    end
    if @start_date.present?
      criterias.push 'DISPATCH DATE'
      criterias.push "#{get_date(@start_date)} to #{get_date(@end_date)}"
      criterias.push ''
    end
    if display_lane_type.present?
      criterias.push 'LANE TYPE'
      criterias.push display_lane_type
      criterias.push ''
    end
    if @date_difference.present?
      criterias.push 'Status'
      criterias.push display_status(@date_difference)
      criterias.push ''
    end

    return criterias
  end

  def display_lane_type
    lane_types = []
    lane_types << "Pickup Lane" if @is_pickup_lane.to_s == 'true'
    lane_types << "Line Haul Lane" if @is_line_haul_lane.to_s == 'true'
    lane_types << "Delivery Lane" if @is_delivery_lane.to_s == 'true'
    lane_str = lane_types.map { |type| "#{type}" }.join(', ')
  end

  def display_status(date_difference)
    status = case
              when date_difference == 0 then "Active"
              when date_difference == 1 then "1 Day"
              when date_difference == 2 then "2 Days"
              when date_difference == 3 then "3 Days"
              when date_difference == 4 then "4 Days"
              when date_difference == 5 then "5 Days"
              when date_difference == 6 then "More than 5 Days"
              else "Total"
            end
  end

  def list_of_attributes
    return @list_of_attributes
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def generate_header
    @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
  end


  def log_time(str)
    start_time = Time.current
    yield if block_given?
    end_time = Time.current
    if (end_time - start_time > 1.0e-5)
      @my_logger.debug("#{str} : @ " + end_time.to_s + ", Time Taken(" + (end_time - start_time).to_s + ")")
    else
      @my_logger.debug("#{str} : @ " + end_time.to_s)
    end
    @my_logger.debug("GC Stats :" + GC.stat.to_s)
  end

end
