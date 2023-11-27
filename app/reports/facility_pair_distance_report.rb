require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'

class FacilityPairDistanceReport

  attr_accessor *FacilityPairDistanceReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns
  ORIGIN_COMPANY_NAME       = 'origin_company_name'
  ORIGIN_COMPANY_CODE       = 'origin_company_code'
  ORIGIN_FACILITY_NAME      = 'origin_facility_name'
  ORIGIN_FACILITY_CODE      = 'origin_facility_code'
  ORIGIN_FACILITY_CITY      = 'origin_facility_city'
  ORIGIN_FACILITY_STATE     = 'origin_facility_state'
  ORIGIN_FACILITY_PIN       = 'origin_facility_pin'
  DESTINATION_COMPANY_NAME  = 'destination_company_name'
  DESTINATION_COMPANY_CODE  = 'destination_company_code'
  DESTINATION_FACILITY_NAME = 'destination_facility_name'
  DESTINATION_FACILITY_CODE = 'destination_facility_code'
  DESTINATION_FACILITY_CITY = 'destination_facility_city'
  DESTINATION_FACILITY_STATE= 'destination_facility_state'
  DESTINATION_FACILITY_PIN  = 'destination_facility_pin'
  DISTANCE                  = 'facility_pair_distance'

  SELECTED_ATTRIBUTES       = [ORIGIN_COMPANY_CODE, ORIGIN_COMPANY_NAME, ORIGIN_FACILITY_CODE, ORIGIN_FACILITY_NAME, DESTINATION_COMPANY_CODE, DESTINATION_COMPANY_NAME, DESTINATION_FACILITY_CODE, DESTINATION_FACILITY_NAME, DISTANCE]
  
  ALL_ATTRIBUTES            = [ORIGIN_COMPANY_NAME, ORIGIN_COMPANY_CODE, ORIGIN_FACILITY_NAME, ORIGIN_FACILITY_CODE, ORIGIN_FACILITY_CITY, ORIGIN_FACILITY_STATE, ORIGIN_FACILITY_PIN, DESTINATION_COMPANY_NAME, DESTINATION_COMPANY_CODE, DESTINATION_FACILITY_NAME, DESTINATION_FACILITY_CODE, DESTINATION_FACILITY_CITY, DESTINATION_FACILITY_STATE, DESTINATION_FACILITY_PIN, DISTANCE]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"
    
    attributes.each do |k, v|
      send "#{k}=", v
    end
    selected_columns.select! { |x| x.strip.length > 0 }
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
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
    origin_coordinate_ids, destination_coordinate_ids = get_origin_destination_coordinates(@origin_facility_id, @destination_facility_id, @origin_company_id, @destination_company_id)
		query = FacilityPair.where(service_provider_id: @current_company.try(:id))
		query = query.where("1 = 0") if origin_coordinate_ids.blank? && destination_coordinate_ids.blank?
    query = query.where(origin_coordinate_id: origin_coordinate_ids) if origin_coordinate_ids.present?
    query = query.where(destination_coordinate_id: destination_coordinate_ids) if destination_coordinate_ids.present?
    query = query.includes(origin_coordinate: :coordinatable, destination_coordinate: :coordinatable)

    query.all.each do |f|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[ORIGIN_COMPANY_NAME]     = f.origin_coordinate.facility.company.try(:name) if selected_columns.include?(ORIGIN_COMPANY_NAME)
      record_obj[ORIGIN_COMPANY_CODE]     = f.origin_coordinate.facility.company.try(:code) if selected_columns.include?(ORIGIN_COMPANY_CODE)
      record_obj[ORIGIN_FACILITY_NAME]    = f.origin_coordinate.facility.try(:name)  if selected_columns.include?(ORIGIN_FACILITY_NAME)
      record_obj[ORIGIN_FACILITY_CODE]    = f.origin_coordinate.facility.try(:code) if selected_columns.include?(ORIGIN_FACILITY_CODE)
      record_obj[ORIGIN_FACILITY_CITY]    = f.origin_coordinate.facility.try(:city) if selected_columns.include?(ORIGIN_FACILITY_CITY)
      record_obj[ORIGIN_FACILITY_STATE]   = f.origin_coordinate.facility.try(:state) if selected_columns.include?(ORIGIN_FACILITY_STATE)
      record_obj[ORIGIN_FACILITY_PIN]     = f.origin_coordinate.facility.try(:pin)  if selected_columns.include?(ORIGIN_FACILITY_PIN)
      record_obj[DESTINATION_COMPANY_NAME]  = f.destination_coordinate.facility.company.try(:name) if selected_columns.include?(DESTINATION_COMPANY_NAME)
      record_obj[DESTINATION_COMPANY_CODE]  = f.destination_coordinate.facility.company.try(:code) if selected_columns.include?(DESTINATION_COMPANY_CODE)
      record_obj[DESTINATION_FACILITY_NAME] = f.destination_coordinate.facility.try(:name) if selected_columns.include?(DESTINATION_FACILITY_NAME)
      record_obj[DESTINATION_FACILITY_CODE] = f.destination_coordinate.facility.try(:code) if selected_columns.include?(DESTINATION_FACILITY_CODE)
      record_obj[DESTINATION_FACILITY_CITY] = f.destination_coordinate.facility.try(:city) if selected_columns.include?(DESTINATION_FACILITY_CITY)
      record_obj[DESTINATION_FACILITY_STATE]= f.destination_coordinate.facility.try(:state) if selected_columns.include?(DESTINATION_FACILITY_STATE)
      record_obj[DESTINATION_FACILITY_PIN]  = f.destination_coordinate.facility.try(:pin) if selected_columns.include?(DESTINATION_FACILITY_PIN)
      record_obj[DISTANCE]                  = f.map_distance

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end
  end

  def get_origin_destination_coordinates(origin_facility_id, destination_facility_id, origin_company_id, destination_company_id)
		origin_coordinate_ids, destination_cooordinate_ids = [nil, nil]

    if origin_facility_id.present?
			origin_coordinate_ids = [Facility.find_by_id(origin_facility_id).try(:coordinate).try(:id)].compact
    else origin_company_id.present?
			origin_coordinate_ids = Facility.where(company_id: origin_company_id).includes(:coordinate).map(&:coordinate).compact.map(&:id)
		end

    if destination_facility_id.present?
			destination_coordinate_ids = [Facility.find_by_id(destination_facility_id).try(:coordinate).try(:id)].compact
    else destination_company_id.present?
			destination_coordinate_ids = Facility.where(company_id: destination_company_id).includes(:coordinate).map(&:coordinate).compact.map(&:id)
		end

    return [origin_coordinate_ids, destination_coordinate_ids]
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
