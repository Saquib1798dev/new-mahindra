require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ConsignmentMonitoringReport
  attr_accessor *ConsignmentMonitoringReportForm::ATTRIBUTES
  attr_reader   :criteria, :lists, :record_array, :ordered_keys, :selected_columns

  FACILITY                        = 'facility'
  SERVICE_OPTIONS                 = 'service_option'
  HOLD_TYPES                      = 'hold_types'
  ACTIVE_IN_LOCATION              = 'active_in_location'
  ACTIVE_IN_TRANSIT               = 'active_in_transit'
  ONE_DAY_IN_LOCATION             = 'one_day_in_location'
  ONE_DAY_IN_TRANSIT              = 'one_day_in_transit'
  TWO_DAYS_IN_LOCATION            = 'two_days_in_location'
  TWO_DAYS_IN_TRANSIT             = 'two_days_in_transit'
  THREE_DAYS_IN_LOCATION          = 'three_days_in_location'
  THREE_DAYS_IN_TRANSIT           = 'three_days_in_transit'
  MORE_THAN_3_DAYS_IN_LOCATION    = 'more_than_3_days_in_location'
  MORE_THAN_3_DAYS_IN_TRANSIT     = 'more_than_3_days_in_transit'
  TOTAL_IN_LOCATION               = 'total_in_location'
  TOTAL_IN_TRANSIT                = 'total_in_transit'

  SELECTED_ATTRIBUTES =[FACILITY, ACTIVE_IN_LOCATION, ACTIVE_IN_TRANSIT, ONE_DAY_IN_LOCATION, ONE_DAY_IN_TRANSIT, TWO_DAYS_IN_LOCATION, TWO_DAYS_IN_TRANSIT, THREE_DAYS_IN_LOCATION, 
                        THREE_DAYS_IN_TRANSIT, MORE_THAN_3_DAYS_IN_LOCATION, MORE_THAN_3_DAYS_IN_TRANSIT, TOTAL_IN_LOCATION, TOTAL_IN_TRANSIT]

  ALL_ATTRIBUTES      =[FACILITY, SERVICE_OPTIONS, ACTIVE_IN_LOCATION, ACTIVE_IN_TRANSIT, ONE_DAY_IN_LOCATION, ONE_DAY_IN_TRANSIT, TWO_DAYS_IN_LOCATION, TWO_DAYS_IN_TRANSIT, THREE_DAYS_IN_LOCATION, 
                        THREE_DAYS_IN_TRANSIT, MORE_THAN_3_DAYS_IN_LOCATION, MORE_THAN_3_DAYS_IN_TRANSIT, TOTAL_IN_LOCATION, TOTAL_IN_TRANSIT, HOLD_TYPES]


  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    @should_print_detailed_report = @summary_by_service== 'true' ||  @summary_by_hold_type == 'true' || @provided_service_option_id.present?
    @selected_columns = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############

    @current_user = user
    @company = user.employed_by
    @current_location = @current_location_is_user_location ? @current_user.facility_id : @current_location
    @delivery_location = @delivery_location_is_user_location ? @current_user.facility_id : @delivery_location

    @date = Date.current
    @start_date = @date.beginning_of_day
    @end_date = @date.end_of_day

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
  end

  def prepare_report

    @record_array = []

    query = Lr.where("service_provider_id = ? and delivered_at is null and transport_orders.state in (?) and last_event_at <= ?", @company.id, Lr::SHIPMENT_SUMMARY_REPORT_STATUSES, Time.now)
    if @eta_date == ConsignmentMonitoringReportForm::PAST
      query = query.where("original_eta < ?", @start_date)
    elsif @eta_date == ConsignmentMonitoringReportForm::TODAY
      query = query.where("original_eta BETWEEN ? AND ?", @start_date, @end_date)
    elsif @eta_date == ConsignmentMonitoringReportForm::TOMORROW
      query = query.where("original_eta BETWEEN ? AND ?", @start_date + 1.day, @end_date + 1.day)
    end
    if @provided_service_option_id.present?
      query = query.where("provided_service_option_id = ?", @provided_service_option_id)
    end

    if @delivery_location.present?
      query = query.where("serving_facility_at_destination_id = ?", @delivery_location)
    end
    if @shipper_id.present?
      query = query.where(shipper_id: @shipper_id)
    else
      #shipper_ids = @current_user.subscribed_or_primary_customer_list.map(&:last)
      query = query.joins(shipper: :vendors).where("company_relationships.vendor_id = ? AND company_relationships.is_primary_customer = ?", @company.id, true)
    end

    if @hold_status == ConsignmentMonitoringReportForm::ONLY_ON_HOLD
      query = query.where("exists (select '1' from consignment_holds where lr_id = transport_orders.id UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id)")
    elsif @hold_status == ConsignmentMonitoringReportForm::NOT_ON_HOLD
      query = query.where("not exists (select '1' from consignment_holds where lr_id = transport_orders.id UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id)")
    end

    if @summary_by_hold_type == 'true'
      conditions_for_single_hold = "  exists (select '1' from consignment_holds where lr_id = transport_orders.id HAVING COUNT(consignment_holds.id) = 1 UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id HAVING COUNT(consignment_holds.id) = 1)"
      cond_array_for_single_hold = [] << conditions_for_single_hold
      @lr_count_for_single_hold = Lr.joins(:holds).where(*cond_array_for_single_hold).where(shipper_id: shipper_ids).group(["Date(convert_tz(last_event_at, '+00:00', '+05:30'))", "current_location_facility_id", "last_known_transit_point_id", "serving_facility_at_destination_id", "provided_service_option_id", "consignment_holds.hold_type"]).count

      conditions_for_multi_hold  = "  exists (select '1' from consignment_holds where lr_id = transport_orders.id HAVING COUNT(consignment_holds.id) > 1 UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id HAVING COUNT(consignment_holds.id) > 1)"
      cond_array_for_multi_hold  = [] << conditions_for_multi_hold
      @lr_count_for_multi_hold  = Lr.joins(:holds).where(*cond_array_for_multi_hold).where(shipper_id: shipper_ids).group(["Date(convert_tz(last_event_at, '+00:00', '+05:30'))", "current_location_facility_id", "last_known_transit_point_id", "serving_facility_at_destination_id"]).count
    else
      @lr_count = query.group(["Date(convert_tz(last_event_at, '+00:00', '+05:30'))", "current_location_facility_id", "last_known_transit_point_id", "serving_facility_at_destination_id", "provided_service_option_id"]).count
    end


    lists.each do |f, ps|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      if @summary_by_service == 'true'  || @provided_service_option_id.present?
        ps.each do |pso, counts|
          if counts.compact.sum != 0
            record_obj[FACILITY]                      = f.first
            record_obj[SERVICE_OPTIONS]               = pso.first
            record_obj[ACTIVE_IN_LOCATION]            = counts[0]
            record_obj[ACTIVE_IN_TRANSIT]             = counts[1]
            record_obj[ONE_DAY_IN_LOCATION]           = counts[2]
            record_obj[ONE_DAY_IN_TRANSIT]            = counts[3]
            record_obj[TWO_DAYS_IN_LOCATION]          = counts[4]
            record_obj[TWO_DAYS_IN_TRANSIT]           = counts[5]
            record_obj[THREE_DAYS_IN_LOCATION]        = counts[6]
            record_obj[THREE_DAYS_IN_TRANSIT]         = counts[7]
            record_obj[MORE_THAN_3_DAYS_IN_LOCATION]  = counts[8]
            record_obj[MORE_THAN_3_DAYS_IN_TRANSIT]   = counts[9]
            record_obj[TOTAL_IN_LOCATION]             = counts[10]
            record_obj[TOTAL_IN_TRANSIT]              = counts[11]

            add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
          end
        end
       elsif @summary_by_hold_type == 'true'
         ps.each do |ht, counts|
          if counts.compact.sum != 0
            record_obj[FACILITY]                      = f.first
            record_obj[HOLD_TYPES]                    = ht
            record_obj[ACTIVE_IN_LOCATION]            = counts[0]
            record_obj[ACTIVE_IN_TRANSIT]             = counts[1]
            record_obj[ONE_DAY_IN_LOCATION]           = counts[2]
            record_obj[ONE_DAY_IN_TRANSIT]            = counts[3]
            record_obj[TWO_DAYS_IN_LOCATION]          = counts[4]
            record_obj[TWO_DAYS_IN_TRANSIT]           = counts[5]
            record_obj[THREE_DAYS_IN_LOCATION]        = counts[6]
            record_obj[THREE_DAYS_IN_TRANSIT]         = counts[7]
            record_obj[MORE_THAN_3_DAYS_IN_LOCATION]  = counts[8]
            record_obj[MORE_THAN_3_DAYS_IN_TRANSIT]   = counts[9]
            record_obj[TOTAL_IN_LOCATION]             = counts[10]
            record_obj[TOTAL_IN_TRANSIT]              = counts[11]

            add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
          end
        end
      else
        counts = ps
        if counts.compact.sum != 0
          record_obj[FACILITY]                      = f.first
          record_obj[ACTIVE_IN_LOCATION]            = counts[0]
          record_obj[ACTIVE_IN_TRANSIT]             = counts[1]
          record_obj[ONE_DAY_IN_LOCATION]           = counts[2]
          record_obj[ONE_DAY_IN_TRANSIT]            = counts[3]
          record_obj[TWO_DAYS_IN_LOCATION]          = counts[4]
          record_obj[TWO_DAYS_IN_TRANSIT]           = counts[5]
          record_obj[THREE_DAYS_IN_LOCATION]        = counts[6]
          record_obj[THREE_DAYS_IN_TRANSIT]         = counts[7]
          record_obj[MORE_THAN_3_DAYS_IN_LOCATION]  = counts[8]
          record_obj[MORE_THAN_3_DAYS_IN_TRANSIT]   = counts[9]
          record_obj[TOTAL_IN_LOCATION]             = counts[10]
          record_obj[TOTAL_IN_TRANSIT]              = counts[11]

          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
        end
      end
    end
  end


  def facility_list
    facilities = []
    if @current_location.present?
      facilities << [Facility.find_by_id(@current_location).name, Facility.find_by_id(@current_location).id]
    else
      facilities = @current_user.has_privilege?(:search_consignment_across_facilities) ? @company.facilities.map { |f| [f.name, f.id] } : @current_user.facilities.map { |f| [f.name, f.id] }
    end
  end

  def provided_service_options_list
    service_option = []
    if @provided_service_option_id.present?
      service_option << [ProvidedServiceOption.find_by_id(@provided_service_option_id).name, ProvidedServiceOption.find_by_id(@provided_service_option_id).id]
    else
      service_option = @company.provided_service_options.map { |f| [f.name, f.id] }
    end
  end

  def all_hold_types
    hold_types = []
    hold_types = @lr_count_for_single_hold.map { |data| data[0][5] }.uniq
    hold_types << "Multiple Holds"
  end

  def lists
    if @lists.blank?
      if @summary_by_service == 'true' || @provided_service_option_id.present?
        Hash[facility_list.map {|f| [f, Hash[provided_service_options_list.map {|k| [k, count_list(f, k)]} ]] }]
      elsif @summary_by_hold_type == 'true'
        Hash[facility_list.map {|f| [f, Hash[all_hold_types.map {|k| [k,count_lists(f, k)]} ]] }]
      else
        Hash[facility_list.map {|f| [f, count_list(f)]} ]
      end
    end
  end


  def count_list(facility_id, provided_service_option_id=nil)
    facility_id = facility_id.last
    inventory_facility_id = Facility.where("inventory_facility_id = ?", facility_id).select(:id).map(&:id)
    provided_service_option_id = provided_service_option_id.last if provided_service_option_id.present?
    counts, location_more_than_3, transit_more_than_3 = [0,0,0,0,0,0,0,0,0,0], 0, 0
    summary_by_service = @summary_by_service == 'true' ? true : false

    @lr_count.try(:each) do |data, count|
      if data[1] != nil && (provided_service_option_id.blank? || data[4] == provided_service_option_id) && ((data[1] == facility_id) || (inventory_facility_id.include? data[1])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        counts[0] += data[0] == @date ? count : 0
        counts[2] += data[0] == @date-1 ? count : 0
        counts[4] += data[0] == @date-2 ? count : 0
        counts[6] += data[0] == @date-3 ? count : 0
        location_more_than_3 += data[0] < @date-3 ? count : 0
      end
      if data[1] == nil && (provided_service_option_id ? data[4] == provided_service_option_id : true) && ((data[2] == facility_id) || (inventory_facility_id.include? data[2])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        counts[1] += data[0] == @date ? count : 0
        counts[3] += data[0] == @date-1 ? count : 0
        counts[5] += data[0] == @date-2 ? count : 0
        counts[7] += data[0] == @date-3 ? count : 0
        transit_more_than_3 += data[0] < @date-3 ? count : 0
      end

    end
    counts[8]  = location_more_than_3
    counts[9]  = transit_more_than_3
    counts[10] = counts.values_at(* counts.each_index.select {|i| i.even?}).sum
    counts[11] = counts.values_at(* counts.each_index.select {|i| i.odd?}).sum

    return counts
  end

  def count_lists(facility_id, hold_type_name)
    facility_id = facility_id.last
    inventory_facility_id = Facility.where("inventory_facility_id = ?", facility_id).select(:id).map(&:id)
    counts, location_more_than_3, transit_more_than_3 = [0,0,0,0,0,0,0,0,0,0], 0, 0
    summary_by_hold_type = @summary_by_hold_type == 'true' ? true : false
    @lr_count_for_single_hold.each do |data, count |
      if data[1] != nil && (hold_type_name.blank? || data[5] == hold_type_name) && ((data[1] == facility_id) || (inventory_facility_id.include? data[1])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        counts[0] += data[0] == @date ? count : 0
        counts[2] += data[0] == @date-1 ? count : 0
        counts[4] += data[0] == @date-2 ? count : 0
        counts[6] += data[0] == @date-3 ? count : 0
        location_more_than_3 += data[0] < @date-3 ? count : 0
     end
      if data[1] == nil && (hold_type_name ? data[5] == hold_type_name : true) && ((data[2] == facility_id) || (inventory_facility_id.include? data[2])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        counts[1] += data[0] == @date ? count : 0
        counts[3] += data[0] == @date-1 ? count : 0
        counts[5] += data[0] == @date-2 ? count : 0
        counts[7] += data[0] == @date-3 ? count : 0
        transit_more_than_3 += data[0] < @date-3 ? count : 0
      end
    end
     @lr_count_for_multi_hold.each do |data, count |
         if data[1] != nil && (hold_type_name.blank? || "Multiple Holds" == hold_type_name) && ((data[1] == facility_id) || (inventory_facility_id.include? data[1])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        count = 1
        counts[0] += data[0] == @date ? count : 0
        counts[2] += data[0] == @date-1 ? count : 0
        counts[4] += data[0] == @date-2 ? count : 0
        counts[6] += data[0] == @date-3 ? count : 0
        location_more_than_3 += data[0] < @date-3 ? count : 0
     end
      if data[1] == nil && (hold_type_name ? "Multiple Holds" == hold_type_name : true) && ((data[2] == facility_id) || (inventory_facility_id.include? data[2])) &&
         (@delivery_location.present? ? data[3] == @delivery_location.to_i : true)
        count = 1
        counts[1] += data[0] == @date ? count : 0
        counts[3] += data[0] == @date-1 ? count : 0
        counts[5] += data[0] == @date-2 ? count : 0
        counts[7] += data[0] == @date-3 ? count : 0
        transit_more_than_3 += data[0] < @date-3 ? count : 0
      end
    end
    counts[8]  = location_more_than_3
    counts[9]  = transit_more_than_3
    counts[10] = counts.values_at(* counts.each_index.select {|i| i.even?}).sum
    counts[11] = counts.values_at(* counts.each_index.select {|i| i.odd?}).sum

    return counts

  end
  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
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
    @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
  end

end
