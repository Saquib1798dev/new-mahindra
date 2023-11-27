require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class InventoryAuditReport
  attr_accessor *InventoryAuditReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  MANUFACTURER          =   "manufacturer"
  PRODUCT               =   "product"
  OWNER                 =   "owner"
  FACILITY              =   "facility"
  LOCATION              =   "location"
  INVENTORY_REFERENCE   =   "inventory_reference"
  FIFO_NO               =   "fifo_no"
  OPERATION             =   "operation"
  REASON_CODE           =   "reason_code"
  #MANIFEST_ID           =   "manifest_id"
  MANIFEST_NUMBER       =   "manifest_number"
  #CONSIGNMENT_ID        =   "consignment_id"
  CONSIGNMENT_NUMBER    =   "consignment_number"
  ADDITIONAL_REFERENCE  =   "additional_reference"
  ADJUSTMENT_NOTES      =   "adjustment_notes"
  OPERATION_DATE        =   "operation_date"
  QUANTITY_BEFORE       =   "quantity_before"
  QUANTITY_AFTER        =   "quantity_after"
  TRAN_QUANTITY         =   "tran_quantity"
  UNIT_OF_MEASURE       =   "UOM"
  USER                  =   "user"


  REPORT_ATTRIBUTES      = [PRODUCT, LOCATION, INVENTORY_REFERENCE, OPERATION, OPERATION_DATE, QUANTITY_BEFORE, TRAN_QUANTITY, USER]
  ADDITIONAL_ATTRIBUTES  = [FACILITY, MANUFACTURER, OWNER, FIFO_NO, REASON_CODE, ADDITIONAL_REFERENCE, ADJUSTMENT_NOTES, QUANTITY_AFTER, UNIT_OF_MEASURE] #, CONSIGNMENT_ID, MANIFEST_ID

  CONSIGNMENT_ATTRIBUTES = [CONSIGNMENT_NUMBER]
  MANIFEST_ATTRIBUTES    = [MANIFEST_NUMBER]

  DATE_ATTRIBUTES    = [OPERATION_DATE]
  TIME_ATTRIBUTES    = []
  NUMERIC_ATTRIBUTES = [QUANTITY_BEFORE, QUANTITY_AFTER] #, CONSIGNMENT_ID, MANIFEST_ID

  def initialize(attributes, user_location=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }

    @should_print_consignment_details = (selected_columns & CONSIGNMENT_ATTRIBUTES).present?  
    @should_print_manifest_details    = (selected_columns & MANIFEST_ATTRIBUTES).present?  
    @should_print_additional_details  = (selected_columns & ADDITIONAL_ATTRIBUTES).present?

    @ordered_keys  = REPORT_ATTRIBUTES 
    @ordered_keys += ADDITIONAL_ATTRIBUTES  if @should_print_additional_details
    @ordered_keys += CONSIGNMENT_ATTRIBUTES if @should_print_consignment_details
    @ordered_keys += MANIFEST_ATTRIBUTES    if @should_print_manifest_details
 
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @my_logger.info "########## range type: #{@date_range_type.inspect}"
    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"

    prepare_report
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    return @record_array
  end

  def owner_name
    owner_id.present? && Company.find_by_id(owner_id).try(:name)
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
  def prepare_report
    @record_array = []

    InventoryAudit.where(*build_conditions_array).includes(build_include_array).find_each(:batch_size => 100) do |audit|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      record_obj[PRODUCT]               = audit.product.try(:display_name) || "#{audit.product_id} : deleted"
      record_obj[LOCATION]              = audit.location
      record_obj[INVENTORY_REFERENCE]   = audit.inventory_reference
      record_obj[OPERATION]             = audit.operation
      record_obj[OPERATION_DATE]        = get_datetime(audit.operation_date)
      record_obj[QUANTITY_BEFORE]       = audit.quantity_before
      record_obj[TRAN_QUANTITY]         = audit.tran_quantity
      if @should_print_additional_details
        record_obj[UNIT_OF_MEASURE]       = audit.product.try(:unit_type)
        record_obj[FACILITY]              = audit.facility.show_name(current_user.employed_by_id)
        record_obj[OWNER]                 = audit.owner.name
        record_obj[MANUFACTURER]          = audit.manufacturer.name
        record_obj[FIFO_NO]               = audit.fifo_no
        record_obj[REASON_CODE]           = audit.reason_code
        #record_obj[MANIFEST_ID]           = audit.manifest_id
        #record_obj[CONSIGNMENT_ID]        = audit.consignment_id
        record_obj[ADDITIONAL_REFERENCE]  = audit.additional_reference
        record_obj[ADJUSTMENT_NOTES]      = audit.adjustment_notes
        record_obj[QUANTITY_AFTER]        = audit.quantity_after
      end
      record_obj[CONSIGNMENT_NUMBER]    = audit.consignment.try(:number) if @should_print_consignment_details
      record_obj[MANIFEST_NUMBER]       = audit.manifest.try(:number) if @should_print_manifest_details
      record_obj[USER] = audit.creator.try(:name)
      
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end 
    sort_report(@record_array) unless @record_array.empty?
  end


  def build_conditions_array
    Array.new.tap do |cond_array|
      cond_array[0] = "operation_date BETWEEN ? AND ?"
      cond_array << @start_date.midnight
      cond_array << @end_date_plus_one.midnight

      cond_array[0] <<  " AND (facility_id in (?) OR ((owner_id = ? OR manufacturer_id = ?) AND facility_id not in (select id from facilities where company_id = ?)))"
      cond_array << current_user.try(:facility_ids) << current_user.try(:employed_by_id) 
      cond_array << current_user.try(:employed_by_id) << current_user.try(:employed_by_id)

      criteria_list = ["owner_id", "facility_id", "product_id", "location", "operation", "reason_code"]

      criteria_list.each do |criteria|
        if self.send(criteria).present?
          cond_array[0] << " AND #{criteria} = ?"
          cond_array << self.send(criteria)
        end
      end
      if consignment_number.present?
        cond_array[0] << " AND consignment_id is not null and exists (select '1' from transport_orders where id = inventory_audits.consignment_id and number = ?)"
        cond_array << consignment_number
      end
    end
  end

  def build_include_array
    Array.new.tap do |include_array|
      include_array << :facility << :product
      include_array << :manufacturer << :owner if @should_print_additional_details
      include_array << :consignment if @should_print_consignment_details
      include_array << :manifest if @should_print_manifest_details
    end
  end

  def current_user
    @current_user ||= User.find_by_id(current_user_id)
  end
end
