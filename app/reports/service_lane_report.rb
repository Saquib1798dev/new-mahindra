require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ServiceLaneReport
  include AdditionalCharges
  attr_accessor *ServiceLaneReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  ORIGIN                      = 'origin'
  DESTINATION                 = 'destination'
  SERVICE_OPTION              = 'service_option'
  TRANSIT                     = 'transit'
  TRANSIT_UOM                 = 'transit_uom'
  ORIGIN_HUB                  = 'origin_hub'
  IN_TRANSIT_HUB              = 'in_transit_hub'
  DESTINATION_HUB             = 'destination_hub'
  LANE_NAME                   = 'lane_name'
  LANE_SERVICE_ID             = 'lane_service_ids'
  LANE_ID                     = 'lane_ids'
  SHIPPER_ID                  = 'shipper_id'
  COMPANY_GROUP_ID            = 'company_group_id'
  TRUCK_CATEGORY_ID           = 'truck_category_id'


  SELECTED_ATTRIBUTES =[ORIGIN, DESTINATION, SERVICE_OPTION, TRANSIT, TRANSIT_UOM, LANE_NAME, LANE_SERVICE_ID]

  ALL_ATTRIBUTES      =[ORIGIN, DESTINATION, SERVICE_OPTION, TRANSIT, TRANSIT_UOM, LANE_NAME, LANE_SERVICE_ID, ORIGIN_HUB, IN_TRANSIT_HUB, DESTINATION_HUB, LANE_ID, SHIPPER_ID, COMPANY_GROUP_ID, TRUCK_CATEGORY_ID]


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

    @current_company = Company.find(@current_company_id)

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
    conditions = "provided_service_option_id = ? "
    provided_service_option = ProvidedServiceOption.find_by_id(@provided_service_option_id)
    if provided_service_option.try(:service_provider_id) != @service_provider && @service_provider.present? && provided_service_option.present?
      provided_service_options = ServiceProvider.find_by_id(@service_provider).provided_service_options.where(service_option_id: provided_service_option.try(:service_option_id))
      provided_service_option = provided_service_options.size == 1 ? provided_service_options.last : nil
    end

    values = [provided_service_option.try(:id)]

    if @origin_facility.present? || @origin_city.present? || @origin_state.present? || @destination_facility.present? || @destination_city.present? || @destination_state.present? || @origin_region.present? || @destination_region.present? || @service_provider.present?

      conditions << "AND exists (select '1' from coordinate_pairs cp, coordinates origin, coordinates destination where 1 = 1"

      if @origin_facility.present? || @origin_city.present? || @origin_state.present? || @origin_region.present?

        conditions <<" AND origin.id = cp.origin_coordinate_id"

        if @origin_facility.present?
          org_fac_id = @origin_facility.split("|").last
          conditions << " AND ((origin.coordinatable_id = ? AND origin.coordinatable_type = ?) or (cp.any_location_in_origin_city = 1 and origin.city = ? and origin.state = ?) or
                          (cp.any_location_in_origin_state = 1 and origin.state = ?))"
          values << org_fac_id << "Facility"
          values << Facility.find_by_id(org_fac_id).try(:city)
          values << Facility.find_by_id(org_fac_id).try(:state)
          values << Facility.find_by_id(org_fac_id).try(:state)
        end

        if @origin_city.present?
          conditions << " AND ((cp.any_location_in_origin_city = 1 and origin.city = ? and origin.state = ?) or (cp.any_location_in_origin_state = 1 and origin.state = ?))"
          values << @origin_city.to_s
          values << City.find_by_name(@origin_city.to_s).try(:state)
          values << City.find_by_name(@origin_city.to_s).try(:state)
        end

        if @origin_state.present?
          conditions << " AND (cp.any_location_in_origin_state = 1 and origin.state = ?)"
          values << @origin_state.to_s
        end

        if @origin_region.present?
          conditions << " AND (origin.coordinatable_id = ? AND origin.coordinatable_type = ?)"
          values << @origin_region.to_i << 'Region'
        end
      end


      if @destination_facility.present? || @destination_city.present? || @destination_state.present? || @destination_region.present?

        conditions <<" AND destination.id = cp.destination_coordinate_id"

        if @destination_facility.present?
          des_fac_id = @destination_facility.split("|").last
          conditions << " AND ( (destination.coordinatable_id = ? AND destination.coordinatable_type = ?) or (cp.any_location_in_destination_city = 1 and destination.city = ? and destination.state = ?) or
                          (cp.any_location_in_destination_state = 1 and destination.state = ?))"
          values << des_fac_id << "Facility"
          values << Facility.find_by_id(des_fac_id).try(:city)
          values << Facility.find_by_id(des_fac_id).try(:state)
          values << Facility.find_by_id(des_fac_id).try(:state)
        end

        if @destination_city.present?
          conditions << " AND ((cp.any_location_in_destination_city = 1 and destination.city = ? and destination.state = ?) or (cp.any_location_in_destination_state = 1 and destination.state = ?))"
          values << @destination_city.to_s
          values << City.find_by_name(@destination_city.to_s).try(:state)
          values << City.find_by_name(@destination_city.to_s).try(:state)
        end

        if @destination_state.present?
          conditions << " AND (cp.any_location_in_destination_state = 1 and destination.state = ?)"
          values << @destination_state.to_s
        end

        if @destination_region.present?
          conditions << " AND (destination.coordinatable_id = ? AND destination.coordinatable_type = ?)"
          values << @destination_region.to_i << 'Region'
        end
      end

      conditions << " AND cp.service_provider_id = ? AND cp.is_service_lane = 1 AND cp.id = lane_services.lane_id "
      values << @service_provider

    end

    if @shipper_id.present?
      conditions << " AND cp.shipper_id = ? )"
      values << @shipper_id
    end

    if @company_group_id.present?
      conditions << " AND cp.company_group_id = ? )"
      values << @company_group_id
    end

    conditions << ")" if @shipper_id.blank? && @company_group_id.blank?
    cond_array = [] << conditions
    cond_array = cond_array + values

    lane_services =  LaneService.where(*cond_array).order('id ASC').all
    @my_logger.info "############ Lane Service size: #{lane_services.size}"
    @my_logger.info "############ Selected Lane Service: #{lane_services.map { |ls| ls.id}.inspect}"

    @record_array = []
    lane_services.each do |ls|
    l = ls.lane
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })


      record_obj[SERVICE_OPTION]    = ls.try(:name)
      record_obj[LANE_NAME]         = l.try(:name)
      record_obj[LANE_SERVICE_ID]   = ls.id
      record_obj[LANE_ID]           = l.try(:id) if selected_columns.include?(LANE_ID)
      record_obj[SHIPPER_ID]        = l.try(:shipper_id) if selected_columns.include?(SHIPPER_ID)
      record_obj[COMPANY_GROUP_ID]  = l.try(:company_group_id) if selected_columns.include?(COMPANY_GROUP_ID)

      if l.any_location_in_origin_city
        record_obj[ORIGIN]      = "#{l.origin_coordinate.try(:city)}, #{l.origin_coordinate.try(:state)}"
      elsif l.any_location_in_origin_state
        record_obj[ORIGIN]      = l.origin_coordinate.try(:state)
      else
        record_obj[ORIGIN]      = l.try(:origin_name)
      end

      if l.any_location_in_destination_city
        record_obj[DESTINATION] = "#{l.destination_coordinate.try(:city)}, #{l.destination_coordinate.try(:state)}"
      elsif l.any_location_in_destination_state
        record_obj[DESTINATION] = l.destination_coordinate.try(:state)
      else
        record_obj[DESTINATION] = l.try(:destination_name)
      end

      if ls.transit_days?
        record_obj[TRANSIT]     = ls.transit_days
        record_obj[TRANSIT_UOM] = "Days"
      elsif ls.transit_hours?
        record_obj[TRANSIT]     = ls.transit_hours
        record_obj[TRANSIT_UOM] = "Hours"
      else
        record_obj[TRANSIT]     = ""
        record_obj[TRANSIT_UOM] = ""
      end
    
    if @should_print_detailed_report == true
      if @include_stops == 'true'
        record_obj[ORIGIN_HUB]     = l.stop_sequences.first.facility.try(:name) if l.stop_sequences.first.present?
        record_obj[IN_TRANSIT_HUB] = l.stop_sequences[1..-2].map{|ss| ss.facility.try(:name)}.join(", ") if l.stop_sequences[1..-2].present?
        record_obj[DESTINATION_HUB]= l.stop_sequences.last.facility.try(:name) if l.stop_sequences.last.present?
      end

    end

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
   if selected_columns.include?(TRUCK_CATEGORY_ID)

      ls.lane_truck_types.each do |lt|

      if lt.transit_days?
        record_obj[TRANSIT]     = lt.transit_days
        record_obj[TRANSIT_UOM] = "Days"
      elsif lt.transit_hours?
        record_obj[TRANSIT]     = lt.transit_hours
        record_obj[TRANSIT_UOM] = "Hours"
      else
        record_obj[TRANSIT]     = ""
        record_obj[TRANSIT_UOM] = ""
      end

      record_obj[TRUCK_CATEGORY_ID] = lt.try(:truck_category).try(:name)

    add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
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
