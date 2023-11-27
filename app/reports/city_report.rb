require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class CityReport
  include AdditionalCharges
  attr_accessor *CityReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  CITY    = 'city'
  STATE   = 'state'
  COUNTRY = 'country'


  SELECTED_ATTRIBUTES =[CITY, STATE]

  ALL_ATTRIBUTES      =[CITY, STATE, COUNTRY]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }
 
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @user_location = user.facility


    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    @record_array = []

    if @state.present?
      cities =  City.where("state = ? AND country_code = 'IN'", @state.to_s).order('id ASC').all
    else
      cities =  City.where("country_code = 'IN'").order('id ASC').all
    end    

    @my_logger.info "############ City size: #{cities.size}"
    @my_logger.info "############ Selected City: #{cities.map { |ci| ci.id}.inspect}"

    @record_array = []
    cities.each do |ci|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })


      record_obj[CITY]    = ci.name
      record_obj[STATE]   = ci.state

      if @should_print_detailed_report == true
        record_obj[COUNTRY]   = "INDIA"
      end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def sort_type(attribute)
    :string
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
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
end
