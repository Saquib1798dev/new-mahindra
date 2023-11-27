require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class SecondaryCustomerReport
  include AdditionalCharges
  attr_accessor *SecondaryCustomerReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  COMPANY_NAME                = 'company_name'
  COMPANY_CODE                = 'company_code'
  FACILITY_ID                 = 'facility_id_id'
  FACILITY_NAME               = 'facility_name'
  FACILITY_CODE               = 'facility_code'
  ADDRESS_LINE_1              = 'address_line_1'
  ADDRESS_LINE_2              = 'address_line_2'
  ADDRESS_LINE_3              = 'address_line_3'
  CITY                        = 'city'
  STATE                       = 'state'
  PIN                         = 'pin'
  PHONE                       = 'phone'
  USER_NAME                   = 'user_name'
  USER_EMAIL                  = 'user_email'
  USER_MOBILE_NUMBER          = 'user_mobile_number'
  IS_SHIP_FROM                = 'is_ship_from'
  IS_SHIP_TO                  = 'is_ship_to'
  LAT                         = 'lat'
  LNG                         = 'lng'
  VERTICAL                    = 'vertical'
  COMPANY_ID                  = 'company_id_id'
  CREATED_AT                  = 'created_at'
  UPDATED_AT                  = 'updated_at'
  CREATED_BY                  = 'created_by'
  UPDATED_BY                  = 'updated_by'
  CREATED_THROUGH             = 'created_through'
  UPDATED_THROUGH             = 'updated_through'
  GST_NO                      = 'gst'
  TIN                         = 'pan'
  FACILITY_CATEGORY_NAME      = 'facility_category_name'


  SELECTED_ATTRIBUTES =[COMPANY_NAME, COMPANY_CODE, FACILITY_ID, FACILITY_NAME, FACILITY_CODE, ADDRESS_LINE_1, ADDRESS_LINE_2, ADDRESS_LINE_3, CITY,
                        STATE, PIN, PHONE, USER_NAME, USER_EMAIL, USER_MOBILE_NUMBER]

  ALL_ATTRIBUTES      =[COMPANY_NAME, COMPANY_CODE, FACILITY_ID, FACILITY_NAME, FACILITY_CODE, ADDRESS_LINE_1, ADDRESS_LINE_2, ADDRESS_LINE_3, CITY,
                        STATE, PIN, PHONE, USER_NAME, USER_EMAIL, USER_MOBILE_NUMBER, IS_SHIP_FROM, IS_SHIP_TO, LAT, LNG, VERTICAL,
                        COMPANY_ID, CREATED_AT, UPDATED_AT, CREATED_BY, UPDATED_BY, CREATED_THROUGH, UPDATED_THROUGH, GST_NO, TIN, FACILITY_CATEGORY_NAME]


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
    @end_date_plus_one = (@end_date + 1).to_date
    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    @record_array = []

    company = user_location.try(:company)
    query = Facility
    relations_to_preload = [:company, :users, :coordinate, :creator, :updater]

    case @type
    when "self"             then query = query.where(company_id: company.try(:id))
    when "primary_customer" then query = query.where(company_id: @primary_customer.presence || company.primary_customer_ids)
    else 
      query = query.where(" exists (select '1' from  company_relationships cr where facilities.company_id  = cr.customer_id and cr.vendor_id = ?) AND 
                            exists (select '1' from company_relationships cr where facilities.company_id = cr.customer_id and cr.vendor_id = ?)", @primary_customer, company.try(:id))
    end # skip the secondary customer who are all not linked to shipx-customer
    if @date_type == SecondaryCustomerReportForm::CREATED_DATE
      query = query.where("created_at BETWEEN ? AND ?", @start_date, @end_date_plus_one) 
    elsif @date_type == SecondaryCustomerReportForm::UPDATED_DATE
      query = query.where("updated_at BETWEEN ? AND ?", @start_date, @end_date_plus_one) 
    end
    query = query.where(city: @city.to_s) if @city.present?
    query = query.where(state: @state.to_s) if @state.present?
    query = query.where(is_ship_from_address: true) if @is_ship_from == 'true'
    query = query.where(is_ship_to_address: true) if @is_ship_to == 'true'
    facility_ids = query.pluck(:id)

    @my_logger.info "############ Facility Ids size: #{facility_ids.size}"
    @my_logger.info "############ Selected facility ids : #{facility_ids.inspect}"

    facility_ids.each_slice(400) do |ids|
      facilities = Facility.where(id: ids).preload(relations_to_preload).all
    facilities.each do |f|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      record_obj[COMPANY_NAME]         = f.company_name
      record_obj[COMPANY_CODE]         = f.company.try(:code)
      record_obj[FACILITY_ID]          = f.id
      record_obj[FACILITY_NAME]        = f.name
      record_obj[FACILITY_CODE]        = f.code
      record_obj[ADDRESS_LINE_1]       = f.address_line1
      record_obj[ADDRESS_LINE_2]       = f.address_line2
      record_obj[ADDRESS_LINE_3]       = f.address_line3
      record_obj[CITY]                 = f.city
      record_obj[STATE]                = f.state
      record_obj[PIN]                  = f.pin
      record_obj[PHONE]                = f.phone_number
      record_obj[USER_NAME]            = f.primary_user.try(:name) if f.primary_user.present?
      record_obj[USER_EMAIL]           = f.primary_user.try(:email) if f.primary_user.present?
      record_obj[USER_MOBILE_NUMBER]   = f.primary_user.try(:mobile_number) if f.primary_user.present?

    if @should_print_detailed_report == true

      record_obj[CREATED_AT]           = f.created_at
      record_obj[UPDATED_AT]           = f.updated_at
      record_obj[CREATED_BY]           = f.try(:creator).try(:name)
      record_obj[UPDATED_BY]           = f.try(:updater).try(:name)
      record_obj[CREATED_THROUGH]      = f.created_through
      record_obj[UPDATED_THROUGH]      = f.updated_through
      record_obj[COMPANY_ID]           = f.company.try(:id)
      record_obj[IS_SHIP_FROM]         = f.is_ship_from_address?
      record_obj[IS_SHIP_TO]           = f.is_ship_to_address?
      record_obj[LAT]                  = f.try(:coordinate).try(:lat_f)
      record_obj[LNG]                  = f.try(:coordinate).try(:lng_f)
      record_obj[VERTICAL]             = f.company.try(:vertical)
      record_obj[GST_NO]               = f.gst_no
      record_obj[TIN]                  = f.tin
      record_obj[FACILITY_CATEGORY_NAME] = f.facility_category.try(:name)
    end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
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
