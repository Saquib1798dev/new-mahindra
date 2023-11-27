require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class InventoryReport
  attr_accessor *InventoryReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  MANUFACTURER          =   "manufacturer"
  PRODUCT               =   "product"
  OWNER                 =   "owner"
  FACILITY              =   "facility"
  LOCATION              =   "location"
  INVENTORY_REFERENCE   =   "inventory_reference"
  FIFO_NO               =   "fifo_no"
  QUANTITY              =   "quantity"
  UNIT_OF_MEASURE       =   "UOM"


  REPORT_ATTRIBUTES      = [PRODUCT, LOCATION, INVENTORY_REFERENCE, QUANTITY]
  ADDITIONAL_ATTRIBUTES  = [OWNER, FACILITY, MANUFACTURER, FIFO_NO, UNIT_OF_MEASURE]

  DATE_ATTRIBUTES    = []
  TIME_ATTRIBUTES    = []
  NUMERIC_ATTRIBUTES = [QUANTITY]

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

    Inventory.where(*build_conditions_array).includes(build_include_array).find_each(:batch_size => 100) do |inventory|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      record_obj[PRODUCT]               = inventory.product.try(:display_name) || "#{inventory.product_id} : deleted"
      record_obj[LOCATION]              = inventory.location
      record_obj[INVENTORY_REFERENCE]   = inventory.inventory_reference
      record_obj[QUANTITY]              = inventory.quantity
      if @should_print_additional_details
        record_obj[UNIT_OF_MEASURE]       = inventory.product.try(:unit_type)
        record_obj[FACILITY]              = inventory.facility.show_name(current_user.employed_by_id)
        record_obj[MANUFACTURER]          = inventory.manufacturer.name
        record_obj[OWNER]                 = inventory.owner.name
        record_obj[FIFO_NO]               = inventory.fifo_no
      end
      
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end 
    sort_report(@record_array) unless @record_array.empty?
  end

  def build_conditions_array
    Array.new.tap do |cond_array|
      cond_array[0] =  "(facility_id in (?) OR ((owner_id = ? OR manufacturer_id = ?) AND facility_id not in (select id from facilities where company_id = ?)))"
      cond_array << current_user.try(:facility_ids) << current_user.try(:employed_by_id) 
      cond_array << current_user.try(:employed_by_id) << current_user.try(:employed_by_id)

      criteria_list = ["owner_id", "facility_id", "product_id", "location"]

      criteria_list.each do |criteria|
        if self.send(criteria).present?
          cond_array[0] << " AND #{criteria} = ?"
          cond_array << self.send(criteria)
        end
      end
      cond_array[0] << " AND quantity <> 0 "
    end
  end

  def build_include_array
    Array.new.tap do |include_array|
      include_array << :product
      include_array << :facility << :manufacturer << :owner if @should_print_additional_details
    end
  end

  def current_user
    @current_user ||= User.find_by_id(current_user_id)
  end
end
