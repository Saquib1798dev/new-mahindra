require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class EmptyLocationsReport
  attr_accessor *EmptyLocationsReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  FACILITY              = "facility"
  SIZE_CODE             = "size_code"
  SIZE_CODE_DESCRIPTION = "size_code_description"
  CAPACITY              = "capacity"
  NUMBER_OF_LOCATIONS   = "number_of_locations"
  TOTAL_CAPACITY        = "total_capacity"
  MAX_WEIGHT            = "max_weight"

  NUMBER_OF_PARTIALLY_FILLED_LOCATIONS = "number_of_partially_filled_locations"




  REPORT_ATTRIBUTES      = [SIZE_CODE_DESCRIPTION, CAPACITY, NUMBER_OF_LOCATIONS, NUMBER_OF_PARTIALLY_FILLED_LOCATIONS, TOTAL_CAPACITY]
  ADDITIONAL_ATTRIBUTES  = [FACILITY, SIZE_CODE, MAX_WEIGHT]

  DATE_ATTRIBUTES    = []
  TIME_ATTRIBUTES    = []
  NUMERIC_ATTRIBUTES = [CAPACITY, NUMBER_OF_LOCATIONS, NUMBER_OF_PARTIALLY_FILLED_LOCATIONS, TOTAL_CAPACITY, MAX_WEIGHT]

  def initialize(attributes, user_location=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end
    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }

    @should_print_additional_details  = (selected_columns & ADDITIONAL_ATTRIBUTES).present?

    @ordered_keys  = REPORT_ATTRIBUTES 
    @ordered_keys += ADDITIONAL_ATTRIBUTES  if @should_print_additional_details
 
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))

    prepare_report
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| column_header(k) })
    return @record_array
  end

  def facility_name
    facility_id.present? && Facility.find_by_id(facility_id).try(:show_name, current_user.try(:employed_by_id))
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  private

  def column_header(column)
    case column
    when CAPACITY then "Capacity Per Locations (cft)"
    when NUMBER_OF_LOCATIONS then "# of Empty Locations"
    when TOTAL_CAPACITY then "Total Capacity (cft)"
    else column.titleize
    end
  end

  def prepare_report
    @record_array = []

    location_size_codes.find_each(:batch_size => 100) do |location_size_code|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      record_obj[SIZE_CODE_DESCRIPTION] = location_size_code.description
      record_obj[CAPACITY]              = location_size_code.capacity_in_cft.to_f
      record_obj[NUMBER_OF_LOCATIONS]   = location_size_code.empty_locations.count
      record_obj[NUMBER_OF_PARTIALLY_FILLED_LOCATIONS]  = location_size_code.locations.reject(&:empty?).count
      record_obj[TOTAL_CAPACITY]        = ((record_obj[CAPACITY] * record_obj[NUMBER_OF_LOCATIONS] ) + ((record_obj[CAPACITY] / 2) * record_obj[NUMBER_OF_PARTIALLY_FILLED_LOCATIONS] )).round(2).to_f
      if @should_print_additional_details
        record_obj[FACILITY]              = location_size_code.facility.show_name(current_user.employed_by_id)
        record_obj[SIZE_CODE]             = location_size_code.name
        record_obj[MAX_WEIGHT]            = location_size_code.max_weight
      end
      
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end 
    sort_report(@record_array) unless @record_array.empty?
  end


  def location_size_codes
    if size_code.present?
      LocationSizeCode.where(facility_id: facility_id, name: size_code)
    else
      LocationSizeCode.where(facility_id: facility_id)
    end
  end

  def current_user
    @current_user ||= User.find_by_id(current_user_id)
  end
end
