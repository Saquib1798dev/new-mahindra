require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class TripMonitoringReport
  attr_accessor *TripMonitoringReportForm::ATTRIBUTES
  attr_reader   :criteria, :lists, :record_array, :ordered_keys, :selected_columns

  FACILITY            = 'facility'
  ACTIVE              = 'active'
  ONE_DAY             = 'one_day'
  TWO_DAYS            = 'two_days'
  THREE_DAYS          = 'three_days'
  FOUR_DAYS           = 'four_days'
  FIVE_DAYS           = 'five_days'
  MORE_THAN_5_DAYS    = 'more_than_5_days'
  TOTAL               = 'total'

  SELECTED_ATTRIBUTES =[FACILITY, ACTIVE, ONE_DAY, TWO_DAYS, THREE_DAYS, FOUR_DAYS, FIVE_DAYS, MORE_THAN_5_DAYS, TOTAL]

  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns =  SELECTED_ATTRIBUTES
    @ordered_keys = SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############
    
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @current_user = user
    @company = user.employed_by
    @current_date = Date.current

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
  end

  def prepare_report

    @record_array = []

    query = Manifest.where(status: 'active')
    query = query.where('manifests.service_provider_id = ? and first_dispatch_date BETWEEN ? and ?', @company.id, @start_date.midnight, @end_date_plus_one.midnight)

    if @is_pickup_lane.to_s == 'true' || @is_line_haul_lane.to_s == 'true' || @is_delivery_lane.to_s == 'true'
      lane_types = []
      lane_types << "coordinate_pairs.is_pickup_lane = true" if @is_pickup_lane.to_s == 'true'
      lane_types << "coordinate_pairs.is_line_haul_lane = true" if @is_line_haul_lane.to_s == 'true'
      lane_types << "coordinate_pairs.is_delivery_lane = true" if @is_delivery_lane.to_s == 'true'
      lane_str = lane_types.map { |type| "#{type}" }.join(' or ')
      query = query.joins(:lane).where(lane_str)
    end

    manifest_ids = query.pluck(:id)

    counts_by_facility(manifest_ids).each do |f, counts|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
      if counts.compact.sum != 0

        record_obj[FACILITY]          = f.first
        record_obj[ACTIVE]            = counts[0]
        record_obj[ONE_DAY]           = counts[1]
        record_obj[TWO_DAYS]          = counts[2]
        record_obj[THREE_DAYS]        = counts[3]
        record_obj[FOUR_DAYS]         = counts[4]
        record_obj[FIVE_DAYS]         = counts[5]
        record_obj[MORE_THAN_5_DAYS]  = counts[6]
        record_obj[TOTAL]             = counts[7]

        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
      end
    end
  end

  def counts_by_facility(manifest_ids=nil)
    return {} if manifest_ids.blank?
    count_by_date_and_facility  = Hash.new(0)

    relations_to_preload = [{lane: [:lane_addnl_attrs, :origin_coordinate, :destination_coordinate]},:visible_planned_stops]
    relations_to_preload.push(:from_challan, {procurement_request: :transport_orders}) if @service_provider_id.present?

    manifest_ids.each_slice(400) do |batch|
      manifests = Manifest.where(id: batch).preload(relations_to_preload).all
      manifests = manifests.select { |m| m.challan.try(:service_provider_id) == @service_provider_id.to_i } if @service_provider_id.present?
  
      manifests.each do |manifest|
        event_date = manifest.last_event_at.present? ? manifest.last_event_at.to_date : @current_date
        facility_id = get_facility_id_for(manifest)
        count_by_date_and_facility[[event_date, facility_id]] += 1
      end
    end

    @counts_by_facility = Hash[facility_list.map {|f| [f, counts_for_facility(count_by_date_and_facility, f.last)]} ]
  end

  def lists
    @counts_by_facility.presence || {} #not clean code. but view is written with this hash
  end

  def get_facility_id_for(manifest)
    lane = manifest.lane
    case      
    when lane.is_delivery_lane? then lane.origin_facility_id.presence || lane.destination_facility_id.presence
    when lane.is_pickup_lane? then lane.destination_facility_id.presence || lane.origin_facility_id.presence
    when lane.is_line_haul_lane? then manifest.visible_planned_stops.sort_by(&:sequence).first.try(:facility_id)
    else nil
    end  
  end

  def facility_list
    facilities = []
    if @current_location.present?
      f = Facility.find_by_id(@current_location)
      facilities = [[f.name, f.id]] if f.present?
    else
      parent = @current_user.has_privilege?(:search_consignment_across_facilities) ? @company : @current_user
      facilities = parent.facilities.map { |f| [f.name, f.id] }
    end
    facilities
  end 

  def counts_for_facility(count_by_date_and_facility, facility_id)
    inventory_facility_ids = Facility.where(inventory_facility_id: facility_id).pluck(:id)
    facility_ids = inventory_facility_ids + [facility_id]
    counts = [0,0,0,0,0,0,0,0]

    count_by_date_and_facility.each do |data, count|
      _event_date, _event_facility_id = data
      _event_date = @current_date if _event_date.blank?
      if _event_facility_id.present? && facility_ids.include?(_event_facility_id)
        counts[0] += _event_date == @current_date ? count : 0
        counts[1] += _event_date == @current_date-1 ? count : 0
        counts[2] += _event_date == @current_date-2 ? count : 0
        counts[3] += _event_date == @current_date-3 ? count : 0
        counts[4] += _event_date == @current_date-4 ? count : 0
        counts[5] += _event_date == @current_date-5 ? count : 0
        counts[6] += _event_date < @current_date-5 ? count : 0
      end
    end
    counts[7]  = counts[0..6].sum
    counts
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
