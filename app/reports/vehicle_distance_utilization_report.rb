require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'

class VehicleDistanceUtilizationReport

  attr_accessor *VehicleDistanceUtilizationReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  VEHICLE_NUMBER      = 'vehicle_number'
  GPS_DISTANCE        = 'gps_distance'
  ODOMETER_DISTANCE   = 'odometer_distance'
  TARGET_DISTANCE     = 'target_distance'
  GPS_PERCENT         = 'gps_percent'
  ODOMETER_PRECENT    = 'odometer_percent'
  NO_OF_TRIPS         = 'no_of_trips'
  EXPECTED_DISTANCE   = 'expected_distance'
  DISTANCE            = 'distance'
  DISTANCE_PERCENT    = 'distance_percent'
  ALL_ATTRIBUTES      = [VEHICLE_NUMBER, NO_OF_TRIPS, DISTANCE, GPS_DISTANCE, ODOMETER_DISTANCE, TARGET_DISTANCE, DISTANCE_PERCENT, GPS_PERCENT, ODOMETER_PRECENT, EXPECTED_DISTANCE]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"
    
    attributes.each do |k, v|
      send "#{k}=", v
    end
    @selected_columns = ALL_ATTRIBUTES
    @ordered_keys     = ALL_ATTRIBUTES
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @user_location = user.facility
    @current_company = user.employed_by

    @my_logger.info "initializtion done, prepare report now"
    prepare_report(@user_location)
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report(user_location)
    @record_array = []

    query = Challan.eager_load(:vehicle).where("((? Between dispatch_date and delivered_at) or (? Between dispatch_date and delivered_at) or (dispatch_date Between ? and ?) or (delivered_at Between ? and ?))", @start_date, @end_date_plus_one, @start_date, @end_date_plus_one, @start_date, @end_date_plus_one)

    query = query.where(shipper_id: @current_company.id)
    query = query.where(state: Lr::DELIVERED)
    query = query.where("attached_vehicle_id is not null")

    if @vehicle_number.present?
      query = query.where("vehicles.registration_number = ?", @vehicle_number)
    end

    @ch_lists = query.order("vehicles.registration_number").group_by(&:vehicle_number)

    @ch_lists.each do |v, chs|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      odometer_distance   = chs.map{|ch| ch.distance_ran.to_f}.sum.round(2)
      distance            = chs.map{|ch| ch.distance.to_f}.sum.round(2)
      gps_distance        = chs.map{|ch| ch.gps_distance.to_f}.sum.round(2)

      vehicle             = Vehicle.where("registration_number = ?", v).first
      attached_vehicle_id = vehicle.attached_vehicle_ids.uniq.first if vehicle.present?
      target_distance     = 0

      if attached_vehicle_id.present?
        attached_vehicle  = AttachedVehicle.find(attached_vehicle_id)
        target_distance   = attached_vehicle.target_distance.to_f
      end

      distance_percent    = target_distance.to_f > 0 ? ((distance.to_f/target_distance)*100) : 0.0
      gps_percent         = target_distance.to_f > 0 ? ((gps_distance.to_f/target_distance)*100) : 0.0
      odometer_percent    = target_distance.to_f > 0 ? ((odometer_distance.to_f/target_distance)*100) : 0.0

      record_obj[VEHICLE_NUMBER]    = v
      record_obj[ODOMETER_DISTANCE] = odometer_distance
      record_obj[DISTANCE]          = distance
      record_obj[GPS_DISTANCE]      = gps_distance
      record_obj[TARGET_DISTANCE]   = target_distance.to_f.round(2)
      record_obj[DISTANCE_PERCENT]  = "#{distance_percent.round(2)} %"
      record_obj[GPS_PERCENT]       = "#{gps_percent.round(2)} %"
      record_obj[ODOMETER_PRECENT]  = "#{odometer_percent.round(2)} %"
      record_obj[EXPECTED_DISTANCE] = chs.sum{|ch| ch.requestable.is_a?(Manifest) ? ch.requestable.trip_distance.to_f : 0}
      record_obj[NO_OF_TRIPS]       = chs.count 

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end
end
