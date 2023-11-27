require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ConsignmentMonitoringReportLrList
  attr_accessor *ConsignmentMonitoringReportForm::ATTRIBUTES + ['limit', 'hold_type','multi_hold','summary_by_hold_type']
  attr_reader   :record_array, :criteria, :ordered_keys, :selected_columns

  CONSIGNMENT_IDS         = 'consignment_ids'
  CONSIGNMENT_NUMBER      = 'consignment_no'
  CONSIGNOR_NAME          = 'consignor'
  SHIPPER_NAME            = 'shipper'
  CONSIGNOR_CITY          = 'consignor_city'
  ORIGIN_PIN              = 'origin_pincode'
  CONSIGNEE_NAME          = 'consignee'
  CONSIGNEE_CITY          = 'consignee_city'
  DESTINATION             = 'delivery_branch'
  DESTINATION_PIN         = 'destination_pincode'
  CURRENT_STATUS          = 'current_status'
  SERVICE_PROVIDER        = 'service_provider'
  BA_NAME                 = 'ba_name'
  DRIVER_NAME             = 'driver_name'
  DRIVER_MOBILE_NUMBER    = 'driver_mobile_number'
  PROVIDED_SERVICE_OPTION = 'service_option'
  ACTUAL_ETA              = 'actual_eta'
  COUNT_STATUS            = 'status'
  LAST_EVENT_AT           = 'last_event_at'
  DISPATCH_DATE           = 'dispatch_date'
  VEHICLE_NUMBER          = 'vehicle_number'
  LAST_EVENT_TYPE         = 'last_event_type'
  LAST_EVENT_DESCRIPTION  = 'last_event_notes'
  ACTUAL_WEIGHT 	        = 'weight'
  VOLUMETRIC_WEIGHT       = 'volumetric_weight'
  FACILITY                = 'facility'
  CUSTOMER_ORIG_ETA       = 'customer_original_eta'
  HOLD_TYPE_NAME          = 'hold_type_name'
  HOLD_TYPE_REASON        = 'hold_type_reason'
  BILLABLE_WEIGHT         = "billable_weight"
  NUMBER_OF_PACKAGES      = "number_of_packages"

  REPORT_ATTRIBUTES   = [CONSIGNMENT_IDS, CONSIGNMENT_NUMBER, FACILITY, CONSIGNOR_NAME, SHIPPER_NAME, CONSIGNOR_CITY, CONSIGNEE_NAME, CONSIGNEE_CITY, CURRENT_STATUS, ORIGIN_PIN, DESTINATION_PIN, DESTINATION,
                         SERVICE_PROVIDER, BA_NAME, DRIVER_NAME, DRIVER_MOBILE_NUMBER, VEHICLE_NUMBER, ACTUAL_WEIGHT, VOLUMETRIC_WEIGHT, PROVIDED_SERVICE_OPTION,
                         COUNT_STATUS, ACTUAL_ETA,CUSTOMER_ORIG_ETA, DISPATCH_DATE, LAST_EVENT_AT, LAST_EVENT_TYPE, LAST_EVENT_DESCRIPTION, HOLD_TYPE_NAME, HOLD_TYPE_REASON, BILLABLE_WEIGHT, NUMBER_OF_PACKAGES]


  def initialize(attributes, user)
    @location_required = attributes.delete('location_required').present?

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"

    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = @location_required ?  REPORT_ATTRIBUTES : REPORT_ATTRIBUTES - [FACILITY]
    @selected_columns = @selected_columns-['shipper'] if attributes['shipper_id'].size == 1
    @ordered_keys = REPORT_ATTRIBUTES

    unless @report_format == HTML_FORMAT
      @selected_columns  -= [CONSIGNMENT_IDS]
      @ordered_keys -= [CONSIGNMENT_IDS]
    else
      @limit = 1000
    end
    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############

    @current_user = user
    @list_of_attributes = attributes
    @company = user.employed_by
    @date_difference = @date_difference.to_i
    @status = @date_difference.even? ? 'In-Location ' : 'In-Transit '
    @date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @start_date = @date.beginning_of_day
    @end_date = @date.end_of_day
    @split_date = (@date_difference == 0 || @date_difference == 1 ) ? 0 : (@date_difference == 2 || @date_difference == 3 ) ? 1 : (@date_difference == 4 || @date_difference == 5 ) ? 2 : 3

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
  end

  def prepare_report
    query = Lr.where("service_provider_id = ? and delivered_at is null and state in (?)", @company.id, Lr::SHIPMENT_SUMMARY_REPORT_STATUSES)

    if @eta_date == ConsignmentMonitoringReportForm::PAST
      query = query.where("original_eta < ?", @start_date)
    elsif @eta_date == ConsignmentMonitoringReportForm::TODAY
      query = query.where("original_eta BETWEEN ? AND ?", @start_date, @end_date)
    elsif @eta_date == ConsignmentMonitoringReportForm::TOMORROW
      query = query.where("original_eta BETWEEN ? AND ?", @start_date + 1.day, @end_date + 1.day)
    end

    ## TODO: How to know if I should get only once that are not on hold (or both hold and not hold) when hold_type is blanks
    if @hold_type.present?
      query = query.where("exists (select '1' from consignment_holds where lr_id = transport_orders.id  HAVING COUNT(consignment_holds.id) = 1 UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id HAVING COUNT(consignment_holds.id) = 1)")
      query = query.where("exists (select '1' from consignment_holds where lr_id = transport_orders.id AND hold_type = ? UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id AND hold_type = ?)", hold_type, hold_type)
    elsif @multi_hold == 'true'
      query = query.where("exists (select '1' from consignment_holds where lr_id = transport_orders.id HAVING COUNT(consignment_holds.id) > 1 UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id HAVING COUNT(consignment_holds.id) > 1)")
    elsif @hold_status == ConsignmentMonitoringReportForm::ONLY_ON_HOLD
      query = query.where("exists (select '1' from consignment_holds where lr_id = transport_orders.id  UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id )")
    elsif @hold_status == ConsignmentMonitoringReportForm::NOT_ON_HOLD #|| or only fetch blank hold types
      query = query.where("not exists (select '1' from consignment_holds where lr_id = transport_orders.id UNION select '1' from consignment_holds where lr_id = transport_orders.outsourced_from_lr_id)")
    end

    if @provided_service_option_id.present?
      query = query.where("provided_service_option_id = ?", @provided_service_option_id.to_i)
    end
    if @delivery_location.present?
      query = query.where("serving_facility_at_destination_id = ?", @delivery_location.to_i)
    end

    if @current_location.present?
      if @date_difference == 10
        query = query.where("current_location_facility_id in (?) and last_event_at <= ?", (Facility.where("inventory_facility_id = ?",@current_location.to_i).map{ |f| f.id} << @current_location.to_i), Time.now)
      elsif @date_difference == 11
        query = query.where("last_known_transit_point_id in (?) AND current_location_facility_id is null and last_event_at <= ?", (Facility.where("inventory_facility_id = ?", @current_location.to_i).map{ |f| f.id} << @current_location.to_i), Time.now)
      elsif @date_difference == 8
        query = query.where("current_location_facility_id in (?) and last_event_at < ?", (Facility.where("inventory_facility_id = ?", @current_location.to_i).map{ |f| f.id} << @current_location.to_i), @start_date - @split_date.days)
      elsif @date_difference == 9
        query = query.where("last_known_transit_point_id in (?) and last_event_at < ? AND current_location_facility_id is null", (Facility.where("inventory_facility_id = ?", @current_location.to_i).map{ |f| f.id} << @current_location.to_i), @start_date - @split_date.days)
      elsif @date_difference.even?
        query = query.where("current_location_facility_id in (?) and last_event_at BETWEEN ? AND ?", (Facility.where("inventory_facility_id = ?", @current_location.to_i).map{ |f| f.id} << @current_location.to_i), @start_date - @split_date.days, @end_date - @split_date.days)
      elsif @date_difference.odd?
        query = query.where("last_known_transit_point_id in (?) and last_event_at BETWEEN ? AND ? AND current_location_facility_id is null", (Facility.where("inventory_facility_id = ?",@current_location.to_i).map{ |f| f.id} << @current_location.to_i), @start_date - @split_date.days, @end_date - @split_date.days)
      end
    else
      facility_id = @current_user.has_privilege?(:search_consignment_across_facilities) ? @company.facilities.map(&:id) : @current_user.facilities.map(&:id)
      all_facility_id = (Facility.where("inventory_facility_id in (?)", facility_id).map(&:id) + facility_id).uniq
      if @date_difference == 10
        query = query.where("current_location_facility_id in (?) and last_event_at <= ?", (all_facility_id), Time.now)
      elsif @date_difference == 11
        query = query.where("last_known_transit_point_id in (?) AND current_location_facility_id is null and last_event_at <= ?", (all_facility_id), Time.now)
      elsif @date_difference == 8
        query = query.where("current_location_facility_id in (?) and last_event_at < ?", (all_facility_id), @start_date - @split_date.days)
      elsif @date_difference == 9
        query = query.where("last_known_transit_point_id in (?) and last_event_at < ? AND current_location_facility_id is null", (all_facility_id), @start_date - @split_date.days)
      elsif @date_difference.even?
        query = query.where("current_location_facility_id in (?) and last_event_at BETWEEN ? AND ?", (all_facility_id), @start_date - @split_date.days, @end_date - @split_date.days)
      elsif @date_difference.odd?
        query = query.where("last_known_transit_point_id in (?) and last_event_at BETWEEN ? AND ? AND current_location_facility_id is null", (all_facility_id), @start_date - @split_date.days, @end_date - @split_date.days)
      end
    end

    shipper_ids = [@shipper_id].flatten.compact
    shipper_ids = @current_user.company.primary_customer_ids if shipper_ids.last.blank?

    in_location = @list_of_attributes['date_difference'].try(:to_i).even? ? true : false

    batch_counter = 1
    query  = query.where(shipper_id: shipper_ids)
    relations_to_preload = [{:quote => :events },{:manifest_lrs => [:sub_manifest, :manifest]},
                            {:manifests => [{:procurement_request => [:lrs]}, :dispatch_events, :events, :sub_manifests]},
                            :events, {:procurement_request => [:lrs , :transport_orders]}, :provided_service,
                            {:secondary_transport_orders => [:vehicle, :provided_service, :service_provider]},
                            {:booked_procurement_response => :service_provider }, :service_provider, :shipper,
                            :consignor_company, :consignee_company, :serving_facility_at_origin, :serving_facility_at_destination,
                            :consignor_address, :consignee_address, {holds: :category_code}, :transport_order_extension, :consignment_invoice,
                            :lr_contents, :from_challan, :contract, :current_location_facility, :last_known_transit_point
                          ]
    @record_array = []
    log_time "Processing Batches" do
      lr_ids = query.pluck(:id).sort
      @count = lr_ids.size
      lr_ids.each_slice(400) do |batch|
        log_time "Processing Batch #{batch_counter}" do
          batch_counter = batch_counter + 1
          lrs = Lr.where(id: batch).preload(relations_to_preload).all
          lrs.each do |lr|
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            if @limit.present?
              record_obj[CONSIGNMENT_IDS]       = lr.id
              record_obj[CONSIGNMENT_NUMBER]    = lr.number
            else
              record_obj[CONSIGNMENT_NUMBER]    = lr.number
            end
            record_obj[CONSIGNOR_NAME]          = "#{lr.consignor_company_name}, #{lr.consignor_city_and_state}"
            record_obj[SHIPPER_NAME]            = lr.try(:shipper).try(:name) if @selected_columns.include?('shipper')
            record_obj[CONSIGNOR_CITY]          = lr.consignor_city
            record_obj[CONSIGNEE_NAME]          = "#{lr.consignee_company_name}, #{lr.consignee_city_and_state}"
            record_obj[CONSIGNEE_CITY]          = lr.consignee_city
            record_obj[ORIGIN_PIN]              = lr.consignor_pin
            record_obj[DESTINATION_PIN]         = lr.consignee_pin
            record_obj[DESTINATION]             = lr.serving_facility_at_destination.try(:name)
            record_obj[CURRENT_STATUS]          = lr.tracking_status
            record_obj[SERVICE_PROVIDER]        = service_provider_name_with_contact(lr)
            record_obj[PROVIDED_SERVICE_OPTION] = lr.provided_service_option.try(:name)
            record_obj[ACTUAL_ETA]              = lr.original_eta.present? ? lr.original_eta.to_date : ''
            record_obj[CUSTOMER_ORIG_ETA]       = lr.master_lr.original_eta.try(:to_date)
            record_obj[COUNT_STATUS]            = lr.last_event_at.present? ? display_status(lr.last_event_at) : ''
            record_obj[DISPATCH_DATE]           = lr.dispatch_date.present? ? lr.dispatch_date.to_date : ''
            secondary = find_sec_lr_or_challan_for_ftl(lr)
            record_obj[BA_NAME]                 = secondary.present? ? secondary.service_provider_name : ''
            record_obj[DRIVER_NAME]             = secondary.present? ? secondary.driver_name : ''
            record_obj[DRIVER_MOBILE_NUMBER]    = secondary.present? ? secondary.driver_mobile_number : ''
            record_obj[VEHICLE_NUMBER]          = secondary.present? ? secondary.vehicle_number : ''
            record_obj[ACTUAL_WEIGHT]           = lr.try(:weight).to_f
            record_obj[VOLUMETRIC_WEIGHT]       = lr.try(:volumetric_weight).to_f
            record_obj[LAST_EVENT_AT]           = lr.last_event_at.to_date
            record_obj[LAST_EVENT_TYPE]         = lr.try(:transport_order_extension).try(:last_event_type)
            record_obj[LAST_EVENT_DESCRIPTION]  = lr.try(:transport_order_extension).try(:last_event_description)
            record_obj[HOLD_TYPE_NAME]          = lr.current_holds
            record_obj[HOLD_TYPE_REASON]        = hold_status_reason(lr)
            record_obj[BILLABLE_WEIGHT]         = lr.try(:chargable_weight).to_f
            record_obj[NUMBER_OF_PACKAGES]      = lr.try(:number_of_packages)
            if @location_required
              location = in_location.present? ?
                         lr.try(:current_location_facility) :
                         lr.try(:last_known_transit_point)
              location = location.try(:inventory_facility).presence || location
              record_obj[FACILITY] = location.try(:name)
            end
            add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
          end
        end
      end
    end
  end

  #-- Hold status reason for dispalying the Consignment monitoring report.
  def hold_status_reason(lr)
      lr.consignment_holds.map do |h|
      remarks = [h.reason, h.remarks].select(&:present?).join(" - ")
      "#{h.hold_type}: (#{remarks})"
      end.join(', ')
  end

  def find_sec_lr_or_challan_for_ftl(lr)
    return nil unless lr.is_full_load?
    lr.secondary_transport_order.presence || 
      lr.manifests.last.try(:challan)
  end

  def service_provider_name_with_contact(lr)
    "#{lr.service_provider.try(:name)} / #{(lr.serving_facility_at_origin.try(:contact_details, "/ "))}"
  end

  def service_provider_with_ba_and_driver_details(lr)
    str = service_provider_name_with_contact(lr)
    secondary = find_sec_lr_or_challan_for_ftl(lr)
    str += " (BA: #{secondary.service_provider_name}) (Driver: #{secondary.driver_name} / #{secondary.driver_mobile_number}) (Vehicle# #{secondary.vehicle_number})" if secondary.present?
    str
  end

  def display_status(last_event_at)
    if (last_event_at.to_date - @date.to_date).to_i == 0
      "#{@status} Active"
    elsif (last_event_at.to_date - @date.to_date).to_i == -1
      "#{@status} 1 Day"
    elsif (last_event_at.to_date - @date.to_date).to_i == -2
      "#{@status} 2 Days"
    elsif (last_event_at.to_date - @date.to_date).to_i == -3
      "#{@status} 3 Days"
    else
      "#{@status} More than 3 Days"
    end
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def criterias_header
    criterias =['','','','']
    if @current_location.present?
      criterias.push 'CURRENT LOCATION'
      criterias.push Facility.find(@current_location).try(:name)
      criterias.push ''
    end
    if @delivery_location.present?
      criterias.push 'DELIVERY BRANCH'
      criterias.push Facility.find(@delivery_location).try(:name)
      criterias.push ''
    end
    if @provided_service_option_id.present?
      criterias.push 'SERVICE OPTION'
      criterias.push ProvidedServiceOption.find(@provided_service_option_id).try(:name)
      criterias.push ''
    end
    if @hold_status.present?
      criterias.push 'HOLD STATUS'
      criterias.push @hold_status.try(:titleize)
      criterias.push ''
    end
    if @shipper_id.present?
      criterias.push 'CUSTOMER'
      criterias.push Company.find(@shipper_id.first).try(:name)
      criterias.push ''
    end
    if @eta_date.present?
      criterias.push 'ETA'
      criterias.push @eta_date
      criterias.push ''
    end
    if @last_event_at.present?
      criterias.push 'Status'
      criterias.push display_status(@last_event_at)
      criterias.push ''
    end


    return criterias
  end

  def total_lrs
    @count
  end

  def list_of_attributes
    return @list_of_attributes
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def log_time(str)
    start_time = Time.current
    yield if block_given?
    end_time = Time.current
    if (end_time - start_time > 1.0e-5)
      @my_logger.debug("#{str} : @ " + end_time.to_s + ", Time Taken(" + (end_time - start_time).to_s + ")")
    else
      @my_logger.debug("#{str} : @ " + end_time.to_s)
    end
    @my_logger.debug("GC Stats :" + GC.stat.to_s)
  end

end
