require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class VehicleUtilizationReport
  attr_accessor *VehicleUtilizationReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :vendor_name, :selected_columns


  NUMBER                                            = 'vhc_no'
  VEHICLE_NUMBER                                    = 'vehicle_no'
  VEHICLE_TYPE                                      = 'vehicle_type'
  DISPATCH_DATE                                     = 'dispatch_date'
  DELIVERY_DATE                                     = 'delivery_date'
  TRIP_CLOSED_DATE                                  = 'trip_closed_date'
  ORIGIN                                            = 'origin'
  CONSIGNOR_FACILITY_NAME                           = 'origin_facility'
  DESTINATION                                       = 'destination'
  CONSIGNEE_FACILITY_NAME                           = 'destination_facility'
  REQUESTABLE_NUMBER                                = 'procured_for'
  VEHICLE_UTILIZATION_LANE_NAME                     = 'lane_name'
  WEIGHT                                            = 'actual_weight'
  BILLABLE_WEIGHT                                   = 'chargeable_weight'
  WEIGHT_UOM                                        = 'weight_uom'
  VEHICLE_UTILIZATION_WEIGHT_UTILIZED_PERCENTAGE    = 'weight_utilized_percentage'
  VEHICLE_UTILIZATION_VOLUME_UTILIZED_PERCENTAGE    = 'volume_utilized_percentage'

  ALL_ATTRIBUTES  = [NUMBER, VEHICLE_NUMBER, VEHICLE_TYPE, ORIGIN, DESTINATION, DISPATCH_DATE, DELIVERY_DATE, REQUESTABLE_NUMBER, VEHICLE_UTILIZATION_LANE_NAME, WEIGHT, BILLABLE_WEIGHT, 
                    WEIGHT_UOM, TRIP_CLOSED_DATE, VEHICLE_UTILIZATION_WEIGHT_UTILIZED_PERCENTAGE, VEHICLE_UTILIZATION_VOLUME_UTILIZED_PERCENTAGE, CONSIGNOR_FACILITY_NAME, 
                    CONSIGNEE_FACILITY_NAME]

  DATE_ATTRIBUTES = [DISPATCH_DATE, DELIVERY_DATE, TRIP_CLOSED_DATE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end
    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = ALL_ATTRIBUTES

    @current_company = user.employed_by

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @selected_columns_hash = ReportDrawer.all_columns.select{|k,v| selected_columns.map{|sc| ReportDrawer.constant_find_by(self.class, sc)}.include?(k)}

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report
    @transport_orders = []
    conditions = "shipper_id = ? and state = ? and type = ? "
    values = [@current_company.id, TransportOrder::DELIVERED, Challan.to_s]

    conditions << " AND (dispatch_date BETWEEN ? AND ?)"
    values << @start_date.midnight
    values << @end_date_plus_one.midnight

    if @service_provider_id.present?
      conditions << " AND service_provider_id = ?"
      values << @service_provider_id
    end

    if @origin_facility_id.present?
      conditions << " AND (consignor_address_id in (?) or serving_facility_at_origin_id = ?)"
      fac_id = Facility.where(inventory_facility_id: @origin_facility_id).map(&:id).push @origin_facility_id
      values << fac_id.uniq
      values << @origin_facility_id
    elsif @origin_city.present? && @origin_state.present?
      conditions << " AND (consignor_city = ? or consignor_state = ?)"
      values << @origin_city
      values << @origin_state
    end

    if @destination_facility_id.present?
      conditions << " AND (consignee_address_id in (?) or serving_facility_at_destination_id = ?)"
      fac_id = Facility.where(inventory_facility_id: @destination_facility_id).map(&:id).push @destination_facility_id
      values << fac_id.uniq
      values << @destination_facility_id
    elsif @destination_city.present? && @destination_state.present?
      conditions << " AND (consignee_city = ? or consignee_state = ?)"
      values << @destination_city
      values << @destination_state
    end

    if @lane_id.present?
      conditions << " AND exists (select '1' from manifests, requests where requests.id = transport_orders.request_id and requestable_id = manifests.id  and requestable_type = 'Manifest'"
      conditions << " and lane_id = ?)"
      values << @lane_id
    end

    if @vehicle_number.present?
      conditions << " AND exists (select '1' from vehicles where id = vehicle_id AND registration_number = ?)"
      values << @vehicle_number
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    transport_orders = TransportOrder.where(*cond_array).order('id ASC').preload(find_preload_of(@selected_columns_hash)).all

    @my_logger.info "############ TransportOrder size: #{transport_orders.size}"
    @my_logger.info "############ Selected TransportOrders: #{transport_orders.map { |c| c.id}.inspect}"


    @record_array = []
    transport_orders.each do |c|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      @selected_columns_hash.each do |method, value|
        method = self.class.const_get(method)
        value = insert_try_to(c, 'c', value)
        if method == NUMBER
          record_obj[method]  = "VHC #{eval(value)}"
        elsif DATE_ATTRIBUTES.include?(method)
          record_obj[method]  = get_date(eval(value))
        else
          record_obj[method]  = eval(value)
        end
      end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end
  
end
