require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehicleDistanceUtilizationReportChallanList
  attr_accessor *VehicleDistanceUtilizationReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  CHALLAN_NUMBER      = 'challan_number'
  GPS_DISTANCE        = 'gps_distance'
  ODOMETER_DISTANCE   = 'odometer_distance'
  PROCURED_FOR        = 'procured_for'
  EXPECTED_DISTANCE   = 'expected_distance'
  DISTANCE            = 'distance'

  ALL_ATTRIBUTES      = [CHALLAN_NUMBER, PROCURED_FOR, DISTANCE, GPS_DISTANCE, ODOMETER_DISTANCE, EXPECTED_DISTANCE]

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
    query = query.where("vehicles.registration_number = ?", @vehicle_number)

    challans = query.all

    challans.each do |c|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[CHALLAN_NUMBER]    = c.number
      record_obj[ODOMETER_DISTANCE] = c.distance_ran.to_f.round(2)
      record_obj[DISTANCE]          = c.distance.to_f.round(2)
      record_obj[GPS_DISTANCE]      = c.gps_distance.to_f.round(2)
      record_obj[PROCURED_FOR]      = c.procured_for
      record_obj[EXPECTED_DISTANCE] = c.requestable.is_a?(Manifest) ? c.requestable.trip_distance.to_f : "" 
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end
end

	
