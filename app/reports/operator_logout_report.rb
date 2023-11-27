require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class OperatorLogoutReport
 
  attr_accessor *OperatorLogoutReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  DATE    = 'date'
  OPERATOR = 'operator'
  GROUP = 'group'
  LOGOUT_TIME= 'logout_time'
  CLOSED_TASK_COUNT='closed_task_count'
  PENDING_TASK_COUNT= 'pending_task_count'
  TOTAL_TASK_COUNT= 'total_task_count'


  SELECTED_ATTRIBUTES =[DATE, OPERATOR, GROUP, LOGOUT_TIME, CLOSED_TASK_COUNT, PENDING_TASK_COUNT, TOTAL_TASK_COUNT]

  ALL_ATTRIBUTES      =[DATE, OPERATOR, GROUP, LOGOUT_TIME, CLOSED_TASK_COUNT, PENDING_TASK_COUNT, TOTAL_TASK_COUNT]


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
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)


    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    @record_array = []
    query = OperatorLogoutDetail.where(group_id: @group_id)
    query = query.where(operator_id: @operator_id) if @operator_id.present?
    query = query.select{|dt| dt.logout_time.to_date >= @start_date.try(:to_date) && dt.logout_time.to_date <= @end_date.try(:to_date)}
    
    @my_logger.info "############ Record size: #{query.size}"
    @my_logger.info "############ Selected City: #{query.map { |ci| ci.id}.inspect}"
    @record_array = []
    query.each do |ci|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })


      record_obj[DATE]    = ci.logout_time.try(:to_date)
      record_obj[OPERATOR]   = ci.operator.try(:name)
      record_obj[GROUP] = ci.try(:group).try(:name)
      record_obj[LOGOUT_TIME] = ci.try(:logout_time).strftime("%I:%M%p")
      record_obj[TOTAL_TASK_COUNT] = ci.try(:closed_task_count).try(:to_i) + ci.try(:pending_task_count).try(:to_i)
      record_obj[CLOSED_TASK_COUNT] = ci.try(:closed_task_count).try(:to_i)
      record_obj[PENDING_TASK_COUNT] = ci.try(:pending_task_count).try(:to_i)
      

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
