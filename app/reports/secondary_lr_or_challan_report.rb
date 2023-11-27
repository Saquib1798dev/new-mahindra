require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class SecondaryLrOrChallanReport
  attr_accessor *SecondaryLrOrChallanReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :vendor_name, :selected_columns


  NUMBER                        = 'lr/VHC/VO_no'
  VENDOR_NAME                   = 'vendor_name'
  VEHICLE_NUMBER                = 'vehicle_no'
  VEHICLE_TYPE                  = 'vehicle_type'
  DISPATCH_DATE                 = 'dispatch_date'
  DISPATCH_TIME                 = 'dispatch_time'
  DISPATCH_REMARKS              = 'dispatch_remarks'
  ORIGIN                        = 'origin'
  DESTINATION                   = 'destination'
  REQUESTABLE_NUMBER            = 'procured_for'
  MANIFEST_LANE                 = 'manifest_route'
  FREIGHT_CHARGE                = 'base_freight_charges'
  LOADING_CHARGE                = 'loading_charges'
  DETENTION_CHARGE              = 'detention_charges'
  OTHER_CHARGES                 = 'other_charges'
  TOTAL_CHARGE                  = 'total_charges'
  COMPUTE_CHARGES               = 'compute_charges'
  FIRST_PAYMENT_DESC            = 'first_payment_notes'
  FIRST_PAYMENT_INR             = 'first_payment'
  FIRST_PAYMENT_MADE_AT         = 'first_payment_made_at'
  SECOND_PAYMENT_DESC           = 'second_payment_notes'
  SECOND_PAYMENT_INR            = 'second_payment'
  SECOND_PAYMENT_MADE_AT        = 'second_payment_made_at'
  PAYMENT                       = 'total_payment'
  BALANCE_PAYABLE               = 'balance_payable'
  NO_OF_CONSIGNMENTS            = 'no_of_consignments'
  NO_OF_CONSIGNMENTS_DELIVERED  = 'no_of_consignments_delivered'
  NO_OF_CONSIGNMENTS_DAMAGED    = 'no_of_consignments_damaged_by_shortage'
  NO_OF_CONSIGNMENTS_PENDING    = 'no_of_consignments_pending_delivery'
  NO_OF_DELIVERY_FEEDBACK       = 'no_of_post_delivery_comments'
  FLEET_OWNER                   = 'fleet_owner'
  FLEET_OWNER_CONTACT           = 'fleet_owner_contact'
  OPERATION_TYPE                = 'operation_type'
  PROVIDED_SERVICE_OPTIONS      = 'service_option'
  DELIVERY_DATE                 = 'delivery_date'
  DELIVERY_TIME                 = 'delivery_time'
  STATUS                        = 'status'
  CONSIGNOR_FACILITY_NAME       = 'consignor_facility_name'
  CONSIGNEE_FACILITY_NAME       = 'consignee_facility_name'
  CURRENT_ETA                   = 'actual_eta'
  ORIG_ETA                      = 'original_eta'
  DELAYED_BY_ETA                = 'delayed_by_eta'
  REASON_FOR_DELAY              = 'reason_for_delay'
  ODOMETER_START                = 'odometer_reading_start'
  ODOMETER_END                  = 'odometer_reading_end'
  EXTRA_HOURS                   = 'additional_hours'
  DISTANCE_RAN                  = 'kms'
  ATTACHED_VEHICLE_ID           = 'attached_vehicle_id'
  WEIGHT                        = 'weight'
  WEIGHT_MEASURE                = 'weight_uom'
  CHARGABLE_WEIGHT              = 'chargable_weight'
  CHARGABLE_WEIGHT_MEASURE      = 'chargable_weight_uom'

  TOTAL_CASH_PAYMENTS           = 'total_cash_payments'
  TOTAL_FUEL_CARD_PAYMENTS      = 'total_fuel_card_payments'
  TRIP_TYPE                     = 'trip_type'
  DRIVER_NAME                   = 'driver_name'
  DRIVER_MOBILE_NUMBER          = 'driver_mobile_number'
  ORIGINAL_SHIPPER_NAME         = 'original_shipper_name'

  PICKUP_ADDITIONAL_KMS         = 'pickup_additional_kms'
  DELIVERY_ADDITIONAL_KMS       = 'delivery_additional_kms'
  TRIP_NOTES                    = 'trip_notes'
  GPS_ID                        = 'gps_identifier'
  GPS_VENDOR                    = 'gps_vendor'

  INDENT_DATE                                  = 'indent_date'
  INDENT_TIME                                  = 'indent_time'
  REQUESTABLE_READY_FOR_PICKUP_DATE            = 'requestable_ready_for_pickup_date'
  REQUESTABLE_READY_FOR_PICKUP_TIME            = 'requestable_ready_for_pickup_time'
  VHC_CREATED_DATE              = 'VHC_created_date'
  VHC_CREATED_TIME              = 'VHC_created_time'
  INDENT_LRS                    = 'indent_lrs'
  VENDOR_CONTACT                = 'vendor_contact'
  ADVANCE_HIRE_AMOUNT           = 'advance_hire_amount'
  CONSIGNOR_CITY                = 'consignor_city'
  CONSIGNEE_CITY                = 'consignee_city'
  CONSIGNOR_STATE               = 'consignor_state'
  CONSIGNEE_STATE               = 'consignee_state'
  DRIVER_LICENSE_NUMBER         = 'driver_license_number'

  FIRST_PAYMENT_MODE                           = 'first_payment_mode'
  FIRST_PAYMENT_ACCOUNT_HOLDER_NAME            = 'first_payment_account_holder_name'
  FIRST_PAYMENT_ACCOUNT_NUMBER                 = 'first_payment_account_number'
  FIRST_PAYMENT_ACCOUNT_PROVIDER_BANK          = 'first_payment_account_provider_bank'
  FIRST_PAYMENT_ACCOUNT_PROVIDER_BRANCH        = 'first_payment_account_provider_branch'
  FIRST_PAYMENT_IFSC_CODE                      = 'first_payment_ifsc_code'
  FIRST_PAYMENT_STATUS                         = 'first_payment_status'
  FIRST_PAYMENT_TDS                            = 'first_payment_tds'
  FIRST_PAYMENT_RECORDED_AT_DATE               = 'first_payment_recorded_at_date'
  FIRST_PAYMENT_RECORDED_AT_TIME               = 'first_payment_recorded_at_time'
  

  SECOND_PAYMENT_MODE                          = 'second_payment_mode'
  SECOND_PAYMENT_ACCOUNT_HOLDER_NAME           = 'second_payment_account_holder_name'
  SECOND_PAYMENT_ACCOUNT_NUMBER                = 'second_payment_account_number'
  SECOND_PAYMENT_ACCOUNT_PROVIDER_BANK         = 'second_payment_account_provider_bank'
  SECOND_PAYMENT_ACCOUNT_PROVIDER_BRANCH       = 'second_payment_account_provider_branch'
  SECOND_PAYMENT_IFSC_CODE                     = 'second_payment_ifsc_code'
  SECOND_PAYMENT_STATUS                        = 'second_payment_status'
  SECOND_PAYMENT_TDS                           = 'second_payment_tds'
  SECOND_PAYMENT_RECORDED_AT_DATE              = 'second_payment_recorded_at_date'
  SECOND_PAYMENT_RECORDED_AT_TIME              = 'second_payment_recorded_at_time'
  

  REMAINING_PAYMENT_DESC                       = 'remaining_payment_notes'
  REMAINING_PAYMENT_INR                        = 'remaining_payment'
  REMAINING_PAYMENT_MADE_AT                    = 'remaining_payment_made_at'

  REMAINING_PAYMENT_MODE                       = 'remaining_payment_mode'
  REMAINING_PAYMENT_ACCOUNT_HOLDER_NAME        = 'remaining_payment_account_holder_name'
  REMAINING_PAYMENT_ACCOUNT_NUMBER             = 'remaining_payment_account_number'
  REMAINING_PAYMENT_ACCOUNT_PROVIDER_BANK      = 'remaining_payment_account_provider_bank'
  REMAINING_PAYMENT_ACCOUNT_PROVIDER_BRANCH    = 'remaining_payment_account_provider_branch'
  REMAINING_PAYMENT_IFSC_CODE                  = 'remaining_payment_ifsc_code'
  REMAINING_PAYMENT_STATUS                     = 'remaining_payment_status'
  REMAINING_PAYMENT_TDS                        = 'remaining_payment_tds'
  REMAINING_PAYMENT_RECORDED_AT_DATE           = 'remaining_payment_recorded_at_date'
  REMAINING_PAYMENT_RECORDED_AT_TIME           = 'remaining_payment_recorded_at_time'
  INDENT_CREATED_BY                            = 'indent_created_by'
  VHC_CREATED_BY                               = 'VHC_created_by'
  VENDOR_PAN                                   = 'vendor_pan'
  SEAL_NUMBERS                                 = 'seal_numbers'
  SPOT_VEHICLE                                 = 'spot_vehicle'

  REQ_WT                                       = 'requestable_weight'


  SELECTED_ATTRIBUTES           = [NUMBER, VENDOR_NAME, VEHICLE_NUMBER, VEHICLE_TYPE, ORIGIN, DESTINATION, REQUESTABLE_NUMBER, MANIFEST_LANE, FREIGHT_CHARGE, TOTAL_CHARGE, PAYMENT,
                                   BALANCE_PAYABLE, DISPATCH_DATE,DISPATCH_TIME,TRIP_TYPE]
                                 
  ALL_ATTRIBUTES                = [NUMBER, VENDOR_NAME, VEHICLE_NUMBER, VEHICLE_TYPE, DISPATCH_DATE,DISPATCH_TIME,DISPATCH_REMARKS, DRIVER_NAME, DRIVER_MOBILE_NUMBER, ORIGIN, DESTINATION, REQUESTABLE_NUMBER, MANIFEST_LANE,
                                   FLEET_OWNER, FLEET_OWNER_CONTACT, FREIGHT_CHARGE, LOADING_CHARGE, OPERATION_TYPE, DETENTION_CHARGE, OTHER_CHARGES, TOTAL_CHARGE, FIRST_PAYMENT_INR,
                                   FIRST_PAYMENT_DESC, FIRST_PAYMENT_MADE_AT, SECOND_PAYMENT_INR, SECOND_PAYMENT_DESC, SECOND_PAYMENT_MADE_AT, PAYMENT, BALANCE_PAYABLE,
                                   NO_OF_CONSIGNMENTS_DELIVERED, NO_OF_CONSIGNMENTS_DAMAGED, NO_OF_CONSIGNMENTS_PENDING, NO_OF_DELIVERY_FEEDBACK, DELIVERY_DATE,DELIVERY_TIME, PROVIDED_SERVICE_OPTIONS,
                                   STATUS, CONSIGNOR_FACILITY_NAME, CONSIGNEE_FACILITY_NAME, CURRENT_ETA, ORIG_ETA, REASON_FOR_DELAY, DELAYED_BY_ETA, ODOMETER_START, ODOMETER_END,
                                   EXTRA_HOURS, DISTANCE_RAN, ATTACHED_VEHICLE_ID, WEIGHT, WEIGHT_MEASURE, NO_OF_CONSIGNMENTS, COMPUTE_CHARGES, CHARGABLE_WEIGHT, CHARGABLE_WEIGHT_MEASURE,  ORIGINAL_SHIPPER_NAME ,
                                   TOTAL_CASH_PAYMENTS, TOTAL_FUEL_CARD_PAYMENTS, PICKUP_ADDITIONAL_KMS, DELIVERY_ADDITIONAL_KMS, TRIP_NOTES,GPS_ID,GPS_VENDOR,TRIP_TYPE, ADVANCE_HIRE_AMOUNT, VHC_CREATED_DATE,  VHC_CREATED_TIME , INDENT_LRS , VENDOR_CONTACT, INDENT_DATE , INDENT_TIME, REQUESTABLE_READY_FOR_PICKUP_DATE ,REQUESTABLE_READY_FOR_PICKUP_TIME, CONSIGNOR_CITY,CONSIGNEE_CITY,CONSIGNOR_STATE,CONSIGNEE_STATE, DRIVER_LICENSE_NUMBER, FIRST_PAYMENT_MODE, FIRST_PAYMENT_ACCOUNT_HOLDER_NAME, FIRST_PAYMENT_ACCOUNT_NUMBER, FIRST_PAYMENT_ACCOUNT_PROVIDER_BANK, FIRST_PAYMENT_ACCOUNT_PROVIDER_BRANCH, FIRST_PAYMENT_IFSC_CODE, FIRST_PAYMENT_STATUS, FIRST_PAYMENT_TDS, 
                                   SECOND_PAYMENT_MODE, SECOND_PAYMENT_ACCOUNT_HOLDER_NAME, SECOND_PAYMENT_ACCOUNT_NUMBER,SECOND_PAYMENT_ACCOUNT_PROVIDER_BANK ,SECOND_PAYMENT_ACCOUNT_PROVIDER_BRANCH , SECOND_PAYMENT_IFSC_CODE , SECOND_PAYMENT_STATUS , SECOND_PAYMENT_TDS, 
                                   REMAINING_PAYMENT_DESC, REMAINING_PAYMENT_INR, REMAINING_PAYMENT_MADE_AT, REMAINING_PAYMENT_MODE,
                                   REMAINING_PAYMENT_ACCOUNT_HOLDER_NAME,REMAINING_PAYMENT_ACCOUNT_NUMBER,REMAINING_PAYMENT_ACCOUNT_PROVIDER_BANK ,
                                   REMAINING_PAYMENT_ACCOUNT_PROVIDER_BRANCH,REMAINING_PAYMENT_IFSC_CODE ,REMAINING_PAYMENT_STATUS,
                                   REMAINING_PAYMENT_TDS,FIRST_PAYMENT_RECORDED_AT_DATE,FIRST_PAYMENT_RECORDED_AT_TIME,SECOND_PAYMENT_RECORDED_AT_DATE,SECOND_PAYMENT_RECORDED_AT_TIME,REMAINING_PAYMENT_RECORDED_AT_DATE,REMAINING_PAYMENT_RECORDED_AT_TIME,INDENT_CREATED_BY,VHC_CREATED_BY,
                                   VENDOR_PAN, SEAL_NUMBERS, SPOT_VEHICLE, REQ_WT]
  ## for sorting
  DATE_ATTRIBUTES     = [DISPATCH_DATE, DELIVERY_DATE, FIRST_PAYMENT_MADE_AT, SECOND_PAYMENT_MADE_AT, CURRENT_ETA, ORIG_ETA]
  NUMERIC_ATTRIBUTES  = [FREIGHT_CHARGE, LOADING_CHARGE, DETENTION_CHARGE, OTHER_CHARGES, TOTAL_CHARGE, COMPUTE_CHARGES,
                         FIRST_PAYMENT_INR, SECOND_PAYMENT_INR, PAYMENT, BALANCE_PAYABLE, NO_OF_CONSIGNMENTS, TOTAL_CASH_PAYMENTS, TOTAL_FUEL_CARD_PAYMENTS,
                         NO_OF_CONSIGNMENTS_DELIVERED, NO_OF_CONSIGNMENTS_DAMAGED, NO_OF_CONSIGNMENTS_PENDING, NO_OF_DELIVERY_FEEDBACK, PICKUP_ADDITIONAL_KMS, DELIVERY_ADDITIONAL_KMS,
                         REMAINING_PAYMENT_INR, FIRST_PAYMENT_TDS,SECOND_PAYMENT_TDS, REMAINING_PAYMENT_TDS]
  TOTALABLE_ATTRIBUTES = NUMERIC_ATTRIBUTES - [FIRST_PAYMENT_INR, SECOND_PAYMENT_INR, COMPUTE_CHARGES, REMAINING_PAYMENT_INR]

  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    @vendor_name = Company.find_by_id(@vendor_company_id).try(:name) if @vendor_company_id.present?
    @user_location = user.facility
    @current_company = @user_location.company

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report(@user_location,user)
    @my_logger.info "REPORT Preparation complete"
  end

  def prepare_report(user_location,user)
    states, m_query = [], Manifest
    @delivered = 'true' if @created != 'true' && @dispatched != 'true' && @delivered != 'true'

    query = TransportOrder.where(shipper_id: @current_company_id)
    states += [TransportOrder::CREATED] if @created == 'true'
    states += [TransportOrder::DISPATCHED] if @dispatched == 'true'
    states += [TransportOrder::DELIVERED] if @delivered == 'true'
    query = query.where(state: states)

    if @attached_vehicles == SecondaryLrOrChallanReportForm::ATTACHED_VEHICLES_EXCLUDE
      query = query.where("type in (?)", [Lr.to_s, Challan.to_s, VehicleOrder.to_s])
      query = query.where("dispatch_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
    else
      query1 = query.where("type = ? AND (created_at BETWEEN ? AND ?)", AttachedVehicleOrder.to_s, @start_date.midnight, @end_date_plus_one.midnight)      
      if @attached_vehicles == SecondaryLrOrChallanReportForm::ATTACHED_VEHICLES_ONLY
        query = query1
      else
        query = query.where("type in (?) AND (dispatch_date BETWEEN ? AND ?)", [Lr.to_s, Challan.to_s, VehicleOrder.to_s], @start_date.midnight, @end_date_plus_one.midnight)
        query = TransportOrder.where(id: [query.select('id').map(&:id), query1.select('id').map(&:id)].flatten.uniq.compact) if query1.present?
      end
    end

    if @chargeable == "yes"
      query = query.where("not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id )")
    elsif @chargeable == "no"
      query = query.where("exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id )")
    end

    if @origin.present? || @origin_is_user_location == 'yes'
      consignor_address = @origin.present? ? [@origin, Facility.find_by_id(@origin).try(:subscribed_facility_ids)] : [user_location.id, user_location.try(:subscribed_facility_ids)]
      query = query.where(consignor_address_id: consignor_address.flatten.compact.uniq)
    elsif @origin.blank? and not user.has_privilege?(:search_consignment_across_facilities)
      user_facility_ids = user.facilities.map(&:id)
      consignor_address = Facility.where(inventory_facility_id: user_facility_ids).map(&:id)
      query = query.where(consignor_address_id: [user_facility_ids+consignor_address].flatten.compact.uniq)
    end
    if @origin_city.present?
      city  = @origin_city.split(%r{,\s*}).first
      state = @origin_city.split(%r{,\s*}).last
      query = query.where(consignor_city: city, consignor_state: state)
    end

    if @destination_city.present?
      city  = @destination_city.split(%r{,\s*}).first
      state = @destination_city.split(%r{,\s*}).last
      query = query.where(consignee_city: city, consignee_state: state)
    end

    if @delayed_by_eta == SecondaryLrOrChallanReportForm::DELAYED_BY_CURRENT_ETA
      query = query.where("((state = ? AND current_eta < delivered_at) OR (state != ? AND current_eta < ?))", Lr::DELIVERED, Lr::DELIVERED, Time.current)
    elsif @delayed_by_eta == SecondaryLrOrChallanReportForm::DELAYED_BY_ORIG_ETA
      query = query.where("((state = ? AND original_eta < delivered_at) OR (state != ? AND original_eta < ?))", Lr::DELIVERED, Lr::DELIVERED, Time.current)
    end

    query = query.where("(vehicle_id in (select id from vehicles where registration_number = ?))", @vehicle_no) if @vehicle_no.present?
    query = query.where(reason_for_delay_code_id: @reason_for_delay_code_id) if @reason_for_delay_code_id.present?
    query = query.where(service_provider_id: @vendor_company_id) if @vendor_company_id.present?
    query = query.where(truck_category_id: @vehicle_type) if @vehicle_type.present?
    query = query.where("provided_service_option_id in (select id from provided_service_options where service_provider_id = transport_orders.service_provider_id and service_option_id in (?))",
                        @current_company.provided_service_options.where(id: @provided_service_option_id).map(&:service_option_id)) if @provided_service_option_id.present?
    m_query = m_query.where(lane_id: @manifest_route) if @manifest_route.present?   
    m_query = m_query.where(number: @procured_for) if @procured_for.present?

    if !m_query.is_a?(Class)
      query = query.where("request_id in (select id from requests where requestable_id in (?))", m_query.map(&:id))
    elsif m_query.is_a?(Class) && @manifest_route.blank? && @procured_for.blank? && [@is_pickup_lane, @is_line_haul_lane, @is_delivery_lane].uniq.size != 1
      lane_operation_types = []
      lane_operation_types += ["is_pickup_lane"] if @is_pickup_lane == 'true'
      lane_operation_types += ["is_line_haul_lane"] if @is_line_haul_lane == 'true'
      lane_operation_types += ["is_delivery_lane"] if @is_delivery_lane == 'true'
      lane_operation_types_str = lane_operation_types.map { |state| "cp.#{state} = '1'" }.join(' OR ')
      query = query.where("(request_id in (select req.id from requests req where requestable_id in (select m.id from manifests m where m.lane_id in (select cp.id from coordinate_pairs cp where #{lane_operation_types_str}))))")
    end

    transport_order_ids = query.select(:id).map(&:id).sort
    query = nil
    @my_logger.info "############--------- TransportOrder size: #{transport_order_ids.size}"

    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
    end
    @record_array = []
    payment_flag = [SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_INCOMPLETE, SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_COMPLETED, SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_NONE].include?(@payment_recording) ? true : false
    relations_to_preload = [:events, :charge_line_items, :payments, :vehicle, :truck_category, :service_provider, :consignor_address, :consignee_address, :provided_service_option, :provided_service]

    transport_order_ids.each_slice(175) do |batch|
      tos = TransportOrder.where(id: batch).preload(relations_to_preload).all
      if payment_flag
        if @payment_recording == SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_INCOMPLETE
         tos = tos.select { |qp| qp.try(:total_charge).to_f > 0.0 && qp.try(:total_advance_paid) < qp.try(:total_charge).to_f }
        elsif @payment_recording == SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_COMPLETED
          tos = tos.select { |qp| qp.try(:total_charge).to_f == 0.0 || qp.try(:total_balance_payable) <= 0.0 }
        elsif @payment_recording == SecondaryLrOrChallanReportForm::PAYMENT_RECORDING_NONE
          tos = tos.select { |qp| qp.try(:total_balance_payable) ==  qp.try(:total_charge).to_f }
        end
      end
      tos.each do |c|
          actual_requestable =    c.is_a?(Challan) ? c.requestable_for_billing : c.requestable
          next if @shipper_id.present? && (!actual_requestable.respond_to?(:shipper_id) || actual_requestable.shipper_id.to_s != @shipper_id.to_s)
           record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
           atc_veh_or_c = c.try(:attached_vehicle_id).present? && AttachedVehicle.find_by_id(c.attached_vehicle_id).presence || c
           atc_veh_or_c = atc_veh_or_c.challan if atc_veh_or_c.is_a?(VehicleOrder) && atc_veh_or_c.challan.present?
           requestable = c.requestable
          record_obj[VENDOR_NAME]     = c.service_provider.try(:name)
          record_obj[VENDOR_PAN]      = c.try(:vendor_pan_number) if selected_columns.include?(VENDOR_PAN)
          if c.class.name == AttachedVehicleOrder.name && atc_veh_or_c.is_a?(AttachedVehicle) && atc_veh_or_c.vehicle_id.blank?
            record_obj[VEHICLE_NUMBER]  = atc_veh_or_c.name
            record_obj[VEHICLE_TYPE]    = atc_veh_or_c.try(:truck_category).try(:name)
          else
            record_obj[VEHICLE_NUMBER]  = atc_veh_or_c.try(:vehicle).try(:registration_number)
            record_obj[VEHICLE_TYPE]    = c.try(:attached_vehicle_id).present? ? atc_veh_or_c.try(:vehicle).try(:truck_category).try(:name) : atc_veh_or_c.try(:truck_category).try(:name)
          end
          record_obj[ORIGIN]          = c.consignor_city_and_state
          record_obj[DESTINATION]     = c.consignee_city_and_state
          record_obj[VENDOR_CONTACT]  = c.service_provider.try(:primary_facility).try(:contact_details) if selected_columns.include?(VENDOR_CONTACT)

          record_obj[FREIGHT_CHARGE]  = c.charges[RatingRule::FREIGHT_CHARGE].to_f
          record_obj[TOTAL_CHARGE]     = c.total_charge
          record_obj[PAYMENT]          = c.total_advance_paid.to_f.round(2)
          record_obj[BALANCE_PAYABLE]  = c.total_balance_payable.to_f.round(2)
          record_obj[REQUESTABLE_NUMBER] = requestable.is_a?(VehicleOrder) ? "VO #{c.requestable.number}" : requestable.try(:number)  if requestable.present?
          record_obj[MANIFEST_LANE]   = actual_requestable.lane.try(:name) if actual_requestable.is_a?(Manifest)
          record_obj[TRIP_TYPE] = actual_requestable.try(:procurement_type) if actual_requestable.is_a?(Manifest)

          if @should_print_detailed_report
            record_obj[GPS_ID] = c.is_a?(Challan) ? c.gps_identifier : ''
            record_obj[GPS_VENDOR] = c.is_a?(Challan) ? c.gps_service_provider_name : ''
            record_obj[CONSIGNOR_FACILITY_NAME] = c.consignor_address.try(:name)
            record_obj[CONSIGNEE_FACILITY_NAME] = c.consignee_address.try(:name)
            record_obj[CONSIGNOR_CITY]          = c.consignor_city.present? ? c.consignor_city : c.consignor_address.try(:city) if selected_columns.include?(CONSIGNOR_CITY)
            record_obj[CONSIGNEE_CITY]          = c.consignee_city.present? ? c.consignee_city : c.consignee_address.try(:city) if selected_columns.include?(CONSIGNEE_CITY)
            record_obj[CONSIGNOR_STATE]         = c.consignor_state.present? ? c.consignor_state : c.consignor_address.try(:state)  if selected_columns.include?(CONSIGNOR_STATE)
            record_obj[CONSIGNEE_STATE]         = c.consignee_state.present? ? c.consignee_state : c.consignee_address.try(:state)  if selected_columns.include?(CONSIGNEE_STATE)
            record_obj[REASON_FOR_DELAY]        = c.reason_for_delay
            record_obj[WEIGHT]                  = c.weight
            record_obj[WEIGHT_MEASURE]          = c.weight_measure
            record_obj[CHARGABLE_WEIGHT]        = c.actual_chargeable_weight_in_measure.round(3)
            record_obj[CHARGABLE_WEIGHT_MEASURE]= c.weight_measure
            record_obj[CURRENT_ETA]             = get_datetime(c.publish_current_eta)
            record_obj[ORIG_ETA]                = get_datetime(c.publish_original_eta)
            record_obj[VHC_CREATED_DATE]        = get_date(c.created_at)
            record_obj[VHC_CREATED_TIME]        = get_time(c.created_at)
            record_obj[INDENT_LRS]              = indent_lrs(requestable ,actual_requestable) if  requestable.is_a?(Request) && selected_columns.include?(INDENT_LRS)
            record_obj[FLEET_OWNER]             = c.fleet_owner
            record_obj[FLEET_OWNER_CONTACT]     = c.fleet_owner_contact
            record_obj[ADVANCE_HIRE_AMOUNT]     = c.advance_hire_amount
            record_obj[INDENT_DATE]             = get_date(requestable.created_at) if requestable.is_a?(Request)
            record_obj[INDENT_TIME]             = get_time(requestable.created_at) if requestable.is_a?(Request)
            record_obj[REQUESTABLE_READY_FOR_PICKUP_DATE]      = get_date(c.requestable_pickup_at) if (requestable.is_a?(Request) || requestable.is_a?(Lr)) && c.respond_to?('requestable_pickup_at')
            record_obj[REQUESTABLE_READY_FOR_PICKUP_TIME]      = get_time(c.requestable_pickup_at) if (requestable.is_a?(Request) || requestable.is_a?(Lr)) && c.respond_to?('requestable_pickup_at')
            record_obj[OPERATION_TYPE]          = actual_requestable.lane.display_operation_type if actual_requestable.is_a?(Manifest) &&  actual_requestable.lane.present?

            no_of_lrs = no_of_consignments(requestable , actual_requestable)  if  actual_requestable.is_a?(Manifest) || requestable.is_a?(Request)

            record_obj[NO_OF_CONSIGNMENTS]      = no_of_lrs
            record_obj[REQ_WT]                  = (no_of_lrs.blank? || !no_of_lrs.zero?) ? c.weight : "0"

            record_obj[LOADING_CHARGE]          = c.charges[TransportOrder::LOADING_CHARGE[:description]].to_f
            record_obj[DETENTION_CHARGE]        = c.charges[RatingRule::DETENTION_CHARGE].to_f
            record_obj[INDENT_CREATED_BY]       = requestable.creator.try(:name) if requestable.is_a?(Request) && selected_columns.include?(INDENT_CREATED_BY)
            record_obj[VHC_CREATED_BY]          = c.created_by if c.is_a?(Challan) && selected_columns.include?(VHC_CREATED_BY)
            record_obj[SPOT_VEHICLE]            = y_or_n(c.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)
            charge_types = [RatingRule::FREIGHT_CHARGE, TransportOrder::LOADING_CHARGE[:description],
                          RatingRule::DETENTION_CHARGE, TransportOrder::PAYMENT[:description] ]
            line_items   = c.charge_line_items.select do |line_item|
              line_item.present? && !charge_types.include?(line_item.description) && line_item.total_charge.to_f != 0
            end
            other_charges = line_items.inject(0.0) do |sum, line_item|
              sum + line_item.total_charge.to_f
            end
            record_obj[OTHER_CHARGES]    = other_charges if other_charges != 0 || c.total_charge.to_f != 0

            record_obj[COMPUTE_CHARGES]  = c.automatic_charge_computation_required?.try(:to_s).try(:titleize)

            payment_line_items           = c.payments.select(&:active?)
          
            record_obj[FIRST_PAYMENT_DESC]    = payment_line_items[0].try(:notes) if selected_columns.include?(FIRST_PAYMENT_DESC)
            record_obj[FIRST_PAYMENT_INR]     = payment_line_items[0].try(:amount) if selected_columns.include?(FIRST_PAYMENT_INR)
            record_obj[FIRST_PAYMENT_MADE_AT] = get_date(payment_line_items[0].try(:payment_date)).presence if selected_columns.include?(FIRST_PAYMENT_MADE_AT)
            record_obj[FIRST_PAYMENT_RECORDED_AT_DATE] = get_date(payment_line_items[0].try(:created_at)).presence if selected_columns.include?(FIRST_PAYMENT_RECORDED_AT_DATE)
            record_obj[FIRST_PAYMENT_RECORDED_AT_TIME] = get_time(payment_line_items[0].try(:created_at)).presence if selected_columns.include?(FIRST_PAYMENT_RECORDED_AT_TIME)
            record_obj[FIRST_PAYMENT_MODE]    = payment_line_items[0].try(:payment_mode) if selected_columns.include?(FIRST_PAYMENT_MODE)
            record_obj[FIRST_PAYMENT_STATUS]  = payment_line_items[0].try(:status).try(:humanize) if selected_columns.include?(FIRST_PAYMENT_STATUS)
            record_obj[FIRST_PAYMENT_TDS]     = payment_line_items[0].try(:tds_amount) if selected_columns.include?(FIRST_PAYMENT_TDS)
           
            payee_account = payment_line_items[0].try(:payee_payment_account)
            record_obj[FIRST_PAYMENT_ACCOUNT_HOLDER_NAME] = payee_account.try(:account_name) if selected_columns.include?(FIRST_PAYMENT_ACCOUNT_HOLDER_NAME)
            record_obj[FIRST_PAYMENT_ACCOUNT_NUMBER] = payee_account.try(:account_number) if selected_columns.include?(FIRST_PAYMENT_ACCOUNT_NUMBER)
            record_obj[FIRST_PAYMENT_ACCOUNT_PROVIDER_BANK] = payee_account.try(:account_provider_name) if selected_columns.include?(FIRST_PAYMENT_ACCOUNT_PROVIDER_BANK)
            record_obj[FIRST_PAYMENT_ACCOUNT_PROVIDER_BRANCH] = payee_account.try(:account_provider_description) if selected_columns.include?(FIRST_PAYMENT_ACCOUNT_PROVIDER_BRANCH)
            record_obj[FIRST_PAYMENT_IFSC_CODE] = payee_account.try(:account_provider_identifier) if selected_columns.include?(FIRST_PAYMENT_IFSC_CODE)
          
            record_obj[SECOND_PAYMENT_DESC]    = payment_line_items[1].try(:notes) if selected_columns.include?(SECOND_PAYMENT_DESC)
            record_obj[SECOND_PAYMENT_INR]     = payment_line_items[1].try(:amount) if selected_columns.include?(SECOND_PAYMENT_INR)
            record_obj[SECOND_PAYMENT_MADE_AT] = get_date(payment_line_items[1].try(:payment_date)).presence if selected_columns.include?(SECOND_PAYMENT_MADE_AT)
            record_obj[SECOND_PAYMENT_RECORDED_AT_DATE] = get_date(payment_line_items[1].try(:created_at)).presence if selected_columns.include?(SECOND_PAYMENT_RECORDED_AT_DATE)
            record_obj[SECOND_PAYMENT_RECORDED_AT_TIME] = get_time(payment_line_items[1].try(:created_at)).presence if selected_columns.include?(SECOND_PAYMENT_RECORDED_AT_TIME)
            record_obj[SECOND_PAYMENT_MODE]    = payment_line_items[1].try(:payment_mode) if selected_columns.include?(SECOND_PAYMENT_MODE)
            record_obj[SECOND_PAYMENT_STATUS]  = payment_line_items[1].try(:status).try(:humanize )if selected_columns.include?(SECOND_PAYMENT_STATUS)
            record_obj[SECOND_PAYMENT_TDS]     = payment_line_items[1].try(:tds_amount) if selected_columns.include?(SECOND_PAYMENT_TDS)
          
            payee_account = payment_line_items[1].try(:payee_payment_account)
            record_obj[SECOND_PAYMENT_ACCOUNT_HOLDER_NAME] = payee_account.try(:account_name) if selected_columns.include?(SECOND_PAYMENT_ACCOUNT_HOLDER_NAME)
            record_obj[SECOND_PAYMENT_ACCOUNT_NUMBER] = payee_account.try(:account_number) if selected_columns.include?(SECOND_PAYMENT_ACCOUNT_NUMBER)
            record_obj[SECOND_PAYMENT_ACCOUNT_PROVIDER_BANK] = payee_account.try(:account_provider_name) if selected_columns.include?(SECOND_PAYMENT_ACCOUNT_PROVIDER_BANK)
            record_obj[SECOND_PAYMENT_ACCOUNT_PROVIDER_BRANCH] = payee_account.try(:account_provider_description) if selected_columns.include?(SECOND_PAYMENT_ACCOUNT_PROVIDER_BRANCH)
            record_obj[SECOND_PAYMENT_IFSC_CODE] = payee_account.try(:account_provider_identifier) if selected_columns.include?(SECOND_PAYMENT_IFSC_CODE)
          
            if payment_line_items.size > 2
              remaining_payments = payment_line_items[2..-1]

              record_obj[REMAINING_PAYMENT_INR] = remaining_payments.sum{|p|  p.amount.to_f } if selected_columns.include?(REMAINING_PAYMENT_INR)
              record_obj[REMAINING_PAYMENT_MODE] = remaining_payments.map(&:payment_mode).compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_MODE)
              record_obj[REMAINING_PAYMENT_TDS] = remaining_payments.sum{|p| p.tds_amount.to_f} if selected_columns.include?(REMAINING_PAYMENT_TDS)
              record_obj[REMAINING_PAYMENT_DESC]  = remaining_payments.map{|p| p.notes.presence }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_DESC)
              record_obj[REMAINING_PAYMENT_MADE_AT] = remaining_payments.map{|p| get_date(p.payment_date).presence }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_MADE_AT)
              record_obj[REMAINING_PAYMENT_RECORDED_AT_DATE] = remaining_payments.map{|p| get_date(p.created_at).presence }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_RECORDED_AT_DATE)
              record_obj[REMAINING_PAYMENT_RECORDED_AT_TIME] = remaining_payments.map{|p| get_time(p.created_at).presence }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_RECORDED_AT_TIME)
              record_obj[REMAINING_PAYMENT_STATUS]  = remaining_payments.map{|s| s.status.humanize }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_STATUS)
            
              record_obj[REMAINING_PAYMENT_ACCOUNT_HOLDER_NAME] = remaining_payments.map{|p| p.payee_payment_account.try(:account_name)  }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_ACCOUNT_HOLDER_NAME)
              record_obj[REMAINING_PAYMENT_ACCOUNT_NUMBER] = remaining_payments.map{|p| p.payee_payment_account.try(:account_number)  }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_ACCOUNT_NUMBER)
              record_obj[REMAINING_PAYMENT_ACCOUNT_PROVIDER_BANK] = remaining_payments.map{|p| p.payee_payment_account.try(:account_provider_name) }.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_ACCOUNT_PROVIDER_BANK)
              record_obj[REMAINING_PAYMENT_ACCOUNT_PROVIDER_BRANCH] = remaining_payments.map{|p| p.payee_payment_account.try(:account_provider_description)  }.compact.join(",") if selected_columns.include?(REMAINING_PAYMENT_ACCOUNT_PROVIDER_BRANCH)
              record_obj[REMAINING_PAYMENT_IFSC_CODE] =  remaining_payments.map{|p| p.payee_payment_account.try(:account_provider_identifier)}.compact.join(", ") if selected_columns.include?(REMAINING_PAYMENT_IFSC_CODE)
                 
            end

            if c.delivered_at.present?
              record_obj[DELIVERY_DATE] = get_date(c.delivered_at)
              record_obj[DELIVERY_TIME] = get_time(c.delivered_at)
            end

            if c.provided_service_option.present?
              record_obj[PROVIDED_SERVICE_OPTIONS] = c.provided_service_option.try(:name)
            end

            if c.state.present?
              record_obj[STATUS] = c.state
            end

            record_obj[DELAYED_BY_ETA] = c.original_eta.present? ? (Time.current || c.delivered_at) > c.original_eta ? "Orig ETA" :
                                       c.current_eta.present? ? (Time.current || c.delivered_at) > c.current_eta ? "Current ETA" : nil : nil : nil

            record_obj[TOTAL_CASH_PAYMENTS] = c.payments.present? ? c.payments.select{|pay| pay.payment_mode == "Cash"}.map(&:amount).sum.to_f.round(2) : ''
            record_obj[TOTAL_FUEL_CARD_PAYMENTS] = c.payments.present? ? c.payments.select{|pay| pay.payment_mode == "Fuel Card"}.map(&:amount).sum.to_f.round(2) : ''
            record_obj[ORIGINAL_SHIPPER_NAME] = requestable.is_a?(Request) ? requestable.requester.try(:name) : requestable.shipper_name if  requestable.respond_to?(:shipper_name)
          end
          record_obj[DISPATCH_REMARKS] = c.events.select{|ev| ev.event_type == "DISPATCHED"}.last.try(:description) if selected_columns.include?('dispatch_remarks')

          if c.is_a?(Challan)
            num_prefix = c.is_a?(VehicleOrder) ? "VO" : "VHC"
            record_obj[NUMBER] = "#{num_prefix} #{c.number}"
            requestable = c.requestable
            if requestable.present?
              record_obj[DISPATCH_DATE] = get_date(c.dispatch_date)
              record_obj[DISPATCH_TIME] = get_time(c.dispatch_date)
              if @should_print_detailed_report
                if actual_requestable.is_a?(Manifest)
                  record_obj[NO_OF_CONSIGNMENTS_DELIVERED]= actual_requestable.number_of_lrs_delivered if actual_requestable.delivery?
                  record_obj[NO_OF_CONSIGNMENTS_DAMAGED]  = actual_requestable.number_of_lrs_damaged if actual_requestable.delivery?
                  record_obj[NO_OF_CONSIGNMENTS_PENDING]  = actual_requestable.number_of_lrs_pending_delivery if actual_requestable.delivery?
                  record_obj[ODOMETER_START]              = c.odometer_start
                  record_obj[ODOMETER_END]                = c.odometer_end
                  record_obj[EXTRA_HOURS]                 = c.extra_hours
                  record_obj[DISTANCE_RAN]                = c.distance_ran
                  record_obj[ATTACHED_VEHICLE_ID]         = c.attached_vehicle_id

                  pickup_kms = c.try(:transport_order_extension).try(:pickup_additional_kms) || 0
                  del_kms    = c.try(:transport_order_extension).try(:delivery_additional_kms) || 0

                  record_obj[PICKUP_ADDITIONAL_KMS]       = pickup_kms
                  record_obj[DELIVERY_ADDITIONAL_KMS]     = del_kms
                  record_obj[TRIP_NOTES]                  = c.try(:transport_order_extension).try(:trip_notes)

                end
                #if selected_columns.include?(NO_OF_DELIVERY_FEEDBACK)
                #  record_obj[NO_OF_DELIVERY_FEEDBACK] = requestable.is_a?(VehicleOrder) ? requestable.requestable.try(:number_of_delivery_feedback_events)
                #                                                                    : requestable.number_of_delivery_feedback_events
                #end
                record_obj[DRIVER_NAME]          = c.driver_name
                record_obj[DRIVER_MOBILE_NUMBER] = c.driver_mobile_number
                record_obj[DRIVER_LICENSE_NUMBER] = c.driver_license_number
                record_obj[SEAL_NUMBERS] = c.try(:seal_number) if selected_columns.include?(SEAL_NUMBERS)
              end
            end
          else
            record_obj[NUMBER] = c.class.name == AttachedVehicleOrder.name ? "AVHC #{c.number}" : "LR #{c.number}"
            if c.dispatch_date.present?
              record_obj[DISPATCH_DATE] = get_date(c.dispatch_date)
              record_obj[DISPATCH_TIME] = get_time(c.dispatch_date)
            else
              record_obj[DISPATCH_DATE] = get_date(c.ready_for_pickup_at)
              record_obj[DISPATCH_TIME] = get_time(c.ready_for_pickup_at)
            end
          end
          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += @record_array.last[totalable_column].to_f if total_record_obj.respond_to?("#{totalable_column}=") }
          end
      end
    end
    sort_report(@record_array) unless @record_array.empty?
    if totalable_columns.present? && totalable_columns.size > 0
      add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
    end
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

  def get_aggregate_info(v)
    number_of_consignments, number_of_items = 0,0
    v.each do |element|
      number_of_consignments = number_of_consignments + 1
      number_of_items        = number_of_items + element.number_of_packages
    end
    [number_of_consignments, number_of_items]
  end

   def indent_lrs(requestable, actual_requestable)
    if actual_requestable.blank? && requestable.respond_to?(:lrs)
	     actual_requestable.try(:lrs).try(:number)
    else
      actual_requestable.is_a?(Lr) ? actual_requestable.number : actual_requestable.respond_to?(:lrs) ? actual_requestable.lrs.map(&:number).join(", ") : nil
    end
  end

  def no_of_consignments(requestable , actual_requestable)
    if actual_requestable.blank? && requestable.respond_to?(:lrs)
       actual_requestable.try(:lrs).try(:count)
    else
       actual_requestable.is_a?(Lr) ? 1 :  actual_requestable.respond_to?(:lrs) ? actual_requestable.lrs.count : nil
    end
  end

end
