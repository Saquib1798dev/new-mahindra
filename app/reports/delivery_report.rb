
require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class DeliveryReport
  include AdditionalCharges
  attr_accessor *DeliveryReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  REQUEST_CREATION_DATE     = 'ready_for_pickup_date'
  REQUEST_CREATION_TIME     = 'ready_for_pickup_time'
  REQUEST_CREATION_DATE_TIME= 'ready_for_pickup_date_time'
  EXPECTED_PICKUP_DATE      = 'expected_pickup_date'
  EXPECTED_PICKUP_TIME      = 'expected_pickup_time'
  CONSIGNEE_FACILITY_NAME   = 'consignee_facility_name'
  CONSIGNEE_NAME            = 'consignee_name'
  CONSIGNEE_COMPANY_NAME    = 'consignee_company_name'
  CONSIGNEE_ADDRESS         = 'consignee_address'
  CONSIGNEE_PHONE           = 'consignee_phone'
  CONSIGNEE_CITY            = 'consignee_city'
  CONSIGNEE_PIN             = 'consignee_pin'
  CONSIGNEE_FACILITY_CODE   = 'consignee_facility_code'
  CONSIGNOR_NAME            = 'consignor_name'
  CONSIGNOR_COMPANY_NAME    = 'consignor_company_name'
  CONSIGNOR_ADDRESS         = 'consignor_address'
  CONSIGNOR_PHONE           = 'consignor_phone'
  CONSIGNOR_CITY            = 'consignor_city'
  CONSIGNOR_PIN             = 'consignor_pin'
  CONSIGNOR_FACILITY_NAME   = 'consignor_facility_name'
  CONSIGNOR_FACILITY_CODE   = 'consignor_facility_code'
  CONSIGNEE_CATEGORY        = 'category'
  CONSIGNOR_CATEGORY        = 'consignor_category'
  ORIGIN_STATE              = 'origin_state'
  DESTINATION_STATE         = 'destination_state'

  CONSIGNMENT_NUMBER        = 'consignment_no'
  DELIVERY_RECORD_BY        = 'delivery_recorded_by'
  CONSIGNMENT_WEIGHT        = 'weight'
  CONSIGNMENT_WEIGHT_MEASURE= 'weight_uom'
  CONSIGNMENT_VOLUME        = 'volume'
  CONSIGNMENT_VOLUME_MEASURE= 'volume_uom'
  VOLUMETRIC_WEIGHT         = 'volumetric_weight'
  WEIGHT_PER_CFT            = 'weight_per_cft'
  VOLUMETRIC_WEIGHT_MEASURE = 'volumetric_weight_measure'
  CHARGEABLE_WEIGHT         = 'chargeable_weight'
  CHARGEABLE_WEIGHT_MEASURE = 'chargeable_weight_measure'
  REFERENCE_NUMBER          = 'reference_number'
  REFERENCE_1               = 'ref1'
  REFERENCE_2               = 'ref2'
  INVOICE_VALUE             = 'invoice_value'
  CONSIGNMENT_SERVICE       = 'service'
  CONSIGNMENT_SERVICE_OPTION= 'service_option'
  CONSIGNMENT_CREATION_DATE = 'consignment_creation_date'
  CONSIGNMENT_CREATION_TIME = 'consignment_creation_time'
  CONSIGNMENT_STATUS        = 'consignment_status'

  DISPATCH_DATE             = 'dispatch_date'
  DISPATCH_TIME             = 'dispatch_time'
  DISPATCH_DATE_TIME        = 'dispatch_date_time'
  ACTUAL_DISPATCH_DATE      = 'actual_dispatch_date'
  ACTUAL_DISPATCH_TIME      = 'actual_dispatch_time'
  PERMIT_HOLD_REMOVED_AT    = 'permit_hold_removed_at'
  MATERIAL_HOLD_REMOVED_AT  = 'material_hold_removed_at'
  DELIVERY_DATE_TIME        = 'delivery_date_time'
  DELIVERY_DATE             = 'delivery_date'
  DELIVERY_TIME             = 'delivery_time'
  DELIVERED_TO              = 'delivered_to'
  DELIVERY_STATUS           = 'delivery_status'
  DELAYED_BY_ETA            = 'delayed_by_eta'
  REASON_FOR_DELAY          = 'reason_for_delay'
  DELIVERY_REFERENCE_1      = 'delivery_ref_1'
  DELIVERY_REFERENCE_1_TYPE = 'delivery_ref_1_type'
  DELIVERY_REFERENCE_2      = 'delivery_ref_2'
  DELIVERY_REFERENCE_2_TYPE = 'delivery_ref_2_type'
  DELIVERY_NOTES            = 'delivery_notes'
  DELIVERY_FEEDBACK         = 'delivery_feedback'
  TOTAL_CHARGE              = 'total_charge'
  TOTAL_PACKAGE_QUANTITY    = 'total_packages'
  VEHICLE_NUMBER            = 'vehicle_number'
  VEHICLE_TYPE              = 'vehicle_type'
  DRIVER_NUMBER             = 'driver_mobile_number'
  DRIVER_NAME               = 'driver_name'
  DELIVERY_RECORDED_DATE    = 'delivery_recorded_date'
  DELIVERY_DATE_MINUS_DISPATCH_DATE           = 'transit_days'
  DELIVERED_BY_COMPANY      = 'delivered_by_company'
  PAYMENT_MODE              = 'payment_mode'
  ORIGINAL_PAYMENT_MODE     = 'original_payment_mode'
  ORIGINAL_TO_PAY_AMOUNT    = 'original_to_pay_amount'
  PICKUP_TIME               = 'pickup_time'

  PICKUP_ATTEMPT_COUNT      = 'pickup_attempt_count'
  DELIVERY_ATTEMPT_COUNT    = 'delivery_attempt_count'
  PICKUP_ATTEMPT_REASON     = 'pickup_attempt_reason'
  DELIVERY_ATTEMPT_REASON   = 'delivery_attempt_reason'

  ITEM_DESCRIPTION          = 'item_description'
  ITEM_NAME                 = 'item_name'
  ITEM_CATEGORY             = 'item_category'

  POD_COPY_RECEIVED        = 'pod_received'
  POD_COPY_RECEIVED_DATE   = 'pod_received_date'
  EPOD_COPY_RECEIVED_DATE  = 'epod_received_date'
  EPOD_COPY_RECEIVED       = 'epod_received'
  CURRENT_ETA              = 'actual_eta'
  CURRENT_ETA_DATE         = 'actual_eta_date'
  CUSTOMER_ORIG_ETA        = 'customer_original_eta'
  ORIG_ETA                 = 'original_eta'
  ORIG_ETA_DATE            = 'original_eta_date'
  PROVISIONAL_ETA          = 'provisional_eta'
  PROVISIONAL_ETA_DATE     = 'provisional_eta_date'
  DELAY_DAYS               = 'delay_days'
  FREIGHT_CHARGE           = 'base_freight_charge'
  DETENTION_CHARGE         = 'detention_charge'
  ROAD_DROP_CHARGE         = 'delivery_charge'
  LR_CHARGE                = 'lr_charge'
  MISCELLANIOUS_CHARGE     = 'miscellaneous_charge'
  LOADING_CHARGE           = 'loading_charge'
  UNLOADING_CHARGE         = 'unloading_charge'
  SERVICE_TAX              = 'service_tax'
  GREEN_TAX                = 'green_tax'
  MANAGEMENT_FEE           = 'management_fee'
  TO_PAY_CHARGE            = 'to_pay_charge'
  FUEL_SURCHARGE           = 'fuel_surcharge'
  DOCUMENTATION_CHARGE     = 'documentation_charge'
  ODA_CHARGE               = 'oda_charge'
  HANDLING_CHARGE          = 'handling_charge'
  FOHV_CHARGE              = 'fohv_charge'
  COD_CHARGE               = 'cod_charge'
  OTHER_CHARGES            = 'other_charges'
  CONSIGNMENT_CREATED_BY   = 'consignment_created_by'
  INVOICE_ID               = 'shipx_invoice_reference'
  INVOICE_STATUS           = 'invoice_status'
  COD_AMOUNT               = 'cod_amount'
  COD_PAYMENT_MODE         = 'cod_payment_mode'
  COD_PAYMENT_REF1         = 'cod_payment_ref1'
  COD_PAYMENT_REF1_NAME    = 'cod_payment_ref1_name'
  COD_PAYMENT_REF2         = 'cod_payment_ref2'
  COD_PAYMENT_REF2_NAME    = 'cod_payment_ref2_name'

  SHIPPER                  = 'shipper'
  ORIGINAL_SHIPPER         = 'original_shipper'
  PICKUP_BRANCH            = 'pickup_branch'
  DELIVERY_BRANCH          = 'delivery_branch'
  CURRENT_LOCATION         = 'current_location'
  CONSIGNMENT_TYPE         = 'consignment_type'
  LR_NOTES                 = 'lr_notes'

  HAS_COMPUTE_CHARGE       = 'compute_charge'

  LAST_EVENT_DATE         = 'last_event_date'
  LAST_EVENT_TYPE         = 'last_event_type'
  LAST_EVENT_DESCRIPTION  = 'last_event_notes'

  TRIP_NUMBER             = 'trip_number'
  TRIP_REFERENCE          = 'trip_reference'
  INVOICE_DATE            = 'invoice_date'
  PO_NUMBER               = 'po_number'
  PO_ORDER_DATE           = 'po_order_date'
  REACHED_DESTINATION     = 'reached_destination_at'
  EWAY_BILL_DETAILS       = 'eway_bill_details'
  POD_DOCUMENT_ATTACHED   = 'pod_document_attached'
  POD_DOCUMENT_TYPE       = 'pod_document_type'
  NO_OF_TRIPS             = 'no_of_trips'
  DELIVERED_THROUGH       = 'delivered_through'
  SHIPPER_CODE            = 'shipper_code'
  ORIGINAL_SHIPPER_CODE   = 'original_shipper_code'

  INDENT_BOOKING_DATE     = 'indent_booking_date'
  INDENT_BOOKING_TIME     = 'indent_booking_time'
  INDENT_BOOKING_DATE_TIME  = 'indent_booking_date_time'
  PICKEDUP_THROUGH          = 'pickedup_through'
  SEAL_NUMBERS            = 'seal_numbers'
  DELIVERY_VERIFICATION_NUMBER = 'delivery_verification_number'
  RTO_REQUESTED_DATE        = 'rto_requested_date'
  RTO_RECORDED_DATE         = 'rto_recorded_date'
  SPLIT_RECORDED_DATE       = 'split_recorded_date'
  RTO_REQUESTED_TIME        = 'rto_requested_time'
  RTO_RECORDED_TIME         = 'rto_recorded_time'
  SPLIT_RECORDED_TIME       = 'split_recorded_time'

  TRIP_TYPE               = 'trip_type'


  REPORT_ATTRIBUTES   = [CONSIGNMENT_NUMBER, REFERENCE_NUMBER, CONSIGNOR_COMPANY_NAME, CONSIGNEE_COMPANY_NAME, CONSIGNEE_CITY, CONSIGNMENT_WEIGHT, CONSIGNMENT_WEIGHT_MEASURE,
                         TOTAL_PACKAGE_QUANTITY]

  NON_DETAILED_ATTRIBUTES = [ CONSIGNEE_CITY, CONSIGNEE_PIN, CONSIGNEE_COMPANY_NAME, CONSIGNEE_FACILITY_CODE, CONSIGNMENT_NUMBER, CONSIGNMENT_STATUS, INVOICE_STATUS, CONSIGNMENT_WEIGHT, CONSIGNMENT_VOLUME, CONSIGNMENT_VOLUME_MEASURE,
                              CONSIGNMENT_WEIGHT_MEASURE, CONSIGNOR_COMPANY_NAME, CONSIGNOR_FACILITY_CODE,CONSIGNOR_FACILITY_NAME,CONSIGNEE_FACILITY_NAME, CURRENT_ETA, CURRENT_ETA_DATE, DELAY_DAYS, DELAYED_BY_ETA,
                              DELIVERY_DATE, DELIVERY_DATE_MINUS_DISPATCH_DATE, DELIVERY_RECORDED_DATE, DELIVERY_STATUS, EXPECTED_PICKUP_DATE, INVOICE_ID, MATERIAL_HOLD_REMOVED_AT, ORIG_ETA, PROVISIONAL_ETA, PROVISIONAL_ETA_DATE,
                              ORIG_ETA_DATE, PERMIT_HOLD_REMOVED_AT, POD_COPY_RECEIVED, EPOD_COPY_RECEIVED, REFERENCE_1, REFERENCE_2, REFERENCE_NUMBER, REQUEST_CREATION_DATE,  REQUEST_CREATION_DATE_TIME, TOTAL_PACKAGE_QUANTITY, VOLUMETRIC_WEIGHT,VOLUMETRIC_WEIGHT_MEASURE,CHARGEABLE_WEIGHT,CHARGEABLE_WEIGHT_MEASURE,  DELIVERY_DATE_TIME]

  DETAILED_ATTRIBUTES = [  CONSIGNEE_ADDRESS, CONSIGNEE_CATEGORY, CONSIGNOR_CATEGORY, CONSIGNEE_CITY, CONSIGNEE_PIN, DELIVERED_BY_COMPANY,
                          CONSIGNEE_COMPANY_NAME, CONSIGNEE_FACILITY_CODE, CONSIGNEE_NAME, CONSIGNEE_PHONE, CONSIGNMENT_CREATED_BY, CONSIGNMENT_CREATION_DATE, CONSIGNMENT_CREATION_TIME,
                          CONSIGNMENT_NUMBER, CONSIGNMENT_SERVICE, CONSIGNMENT_SERVICE_OPTION, CONSIGNMENT_WEIGHT, CONSIGNMENT_WEIGHT_MEASURE, CONSIGNMENT_VOLUME, CONSIGNMENT_VOLUME_MEASURE, CONSIGNOR_ADDRESS, CONSIGNOR_CITY, CONSIGNOR_PIN,
                          DESTINATION_STATE, CONSIGNOR_COMPANY_NAME, CONSIGNOR_FACILITY_CODE,CONSIGNOR_FACILITY_NAME,CONSIGNEE_FACILITY_NAME, CONSIGNOR_NAME, CONSIGNOR_PHONE, CURRENT_ETA, CURRENT_ETA_DATE, CURRENT_LOCATION,
                          CONSIGNMENT_STATUS, DELAY_DAYS, DELAYED_BY_ETA, DELIVERED_TO, DELIVERY_DATE, DELIVERY_DATE_MINUS_DISPATCH_DATE, DELIVERY_BRANCH, PROVISIONAL_ETA, PROVISIONAL_ETA_DATE,
                          DELIVERY_FEEDBACK, DELIVERY_NOTES, DELIVERY_RECORDED_DATE, DELIVERY_STATUS, DELIVERY_TIME, DETENTION_CHARGE, EXPECTED_PICKUP_DATE, EXPECTED_PICKUP_TIME, PICKUP_TIME,
                          DISPATCH_DATE, DISPATCH_TIME, DISPATCH_DATE_TIME, FREIGHT_CHARGE, ITEM_DESCRIPTION, ITEM_NAME, ITEM_CATEGORY, LAST_EVENT_DATE, LAST_EVENT_TYPE, LAST_EVENT_DESCRIPTION, LR_NOTES, HAS_COMPUTE_CHARGE,
                          INVOICE_ID, INVOICE_STATUS, INVOICE_VALUE, LOADING_CHARGE, MATERIAL_HOLD_REMOVED_AT, MISCELLANIOUS_CHARGE, ORIG_ETA, ORIG_ETA_DATE, ORIGIN_STATE, REQUEST_CREATION_TIME,
                          OTHER_CHARGES, PERMIT_HOLD_REMOVED_AT, PICKUP_BRANCH, POD_COPY_RECEIVED, POD_COPY_RECEIVED_DATE, EPOD_COPY_RECEIVED_DATE, EPOD_COPY_RECEIVED, REASON_FOR_DELAY, REFERENCE_1, REFERENCE_2, REFERENCE_NUMBER,
                          REQUEST_CREATION_DATE,  REQUEST_CREATION_DATE_TIME, ROAD_DROP_CHARGE,PAYMENT_MODE,WEIGHT_PER_CFT, SERVICE_TAX, SHIPPER, ORIGINAL_SHIPPER, TOTAL_CHARGE, LR_CHARGE, DRIVER_NAME, DRIVER_NUMBER, TRIP_NUMBER,CUSTOMER_ORIG_ETA,
                          TOTAL_PACKAGE_QUANTITY, UNLOADING_CHARGE, VEHICLE_NUMBER, VEHICLE_TYPE, VOLUMETRIC_WEIGHT,VOLUMETRIC_WEIGHT_MEASURE,CHARGEABLE_WEIGHT,CHARGEABLE_WEIGHT_MEASURE, DELIVERY_DATE_TIME,TRIP_REFERENCE,INVOICE_DATE, PO_NUMBER, PO_ORDER_DATE,
                          REACHED_DESTINATION, PICKUP_ATTEMPT_COUNT, DELIVERY_ATTEMPT_COUNT, COD_AMOUNT, COD_PAYMENT_MODE, COD_PAYMENT_REF1, COD_PAYMENT_REF1_NAME, COD_PAYMENT_REF2, COD_PAYMENT_REF2_NAME,
                          ODA_CHARGE, HANDLING_CHARGE, FOHV_CHARGE, COD_CHARGE,DELIVERY_RECORD_BY, DOCUMENTATION_CHARGE, GREEN_TAX, TO_PAY_CHARGE, FUEL_SURCHARGE, ORIGINAL_PAYMENT_MODE, ORIGINAL_TO_PAY_AMOUNT, EWAY_BILL_DETAILS, DELIVERY_REFERENCE_1, DELIVERY_REFERENCE_1_TYPE, DELIVERY_REFERENCE_2, DELIVERY_REFERENCE_2_TYPE, POD_DOCUMENT_ATTACHED,  POD_DOCUMENT_TYPE, NO_OF_TRIPS,  DELIVERED_THROUGH , MANAGEMENT_FEE, PICKUP_ATTEMPT_REASON,DELIVERY_ATTEMPT_REASON,SHIPPER_CODE, ORIGINAL_SHIPPER_CODE,
                          INDENT_BOOKING_DATE,TRIP_TYPE, INDENT_BOOKING_TIME, INDENT_BOOKING_DATE_TIME, PICKEDUP_THROUGH, SEAL_NUMBERS, DELIVERY_VERIFICATION_NUMBER, CONSIGNMENT_TYPE,
                          RTO_REQUESTED_DATE, RTO_RECORDED_DATE, SPLIT_RECORDED_DATE, RTO_REQUESTED_TIME, RTO_RECORDED_TIME, SPLIT_RECORDED_TIME]


  ## for sorting
  DATE_ATTRIBUTES     = [ REQUEST_CREATION_DATE, DISPATCH_DATE, ACTUAL_DISPATCH_DATE, PERMIT_HOLD_REMOVED_AT, MATERIAL_HOLD_REMOVED_AT, DELIVERY_DATE, DELIVERY_DATE_TIME, EXPECTED_PICKUP_DATE, DISPATCH_DATE_TIME,  REQUEST_CREATION_DATE_TIME,
                          CONSIGNMENT_CREATION_DATE, POD_COPY_RECEIVED_DATE, EPOD_COPY_RECEIVED_DATE, CURRENT_ETA, CURRENT_ETA_DATE, ORIG_ETA, ORIG_ETA_DATE, LAST_EVENT_DATE, PROVISIONAL_ETA, PROVISIONAL_ETA_DATE, RTO_REQUESTED_DATE, SPLIT_RECORDED_DATE, RTO_RECORDED_DATE]
  TIME_ATTRIBUTES     = [ CONSIGNMENT_CREATION_TIME, DISPATCH_TIME, ACTUAL_DISPATCH_TIME, DELIVERY_TIME, REQUEST_CREATION_TIME, EXPECTED_PICKUP_TIME, PICKUP_TIME, RTO_REQUESTED_TIME, SPLIT_RECORDED_TIME, RTO_RECORDED_TIME]
  NUMERIC_ATTRIBUTES  = [ INVOICE_VALUE, TOTAL_PACKAGE_QUANTITY, TOTAL_CHARGE, DELIVERY_DATE_MINUS_DISPATCH_DATE, DELAY_DAYS,
                          FREIGHT_CHARGE, DETENTION_CHARGE, ROAD_DROP_CHARGE, MISCELLANIOUS_CHARGE, LOADING_CHARGE,LR_CHARGE, ORIGINAL_TO_PAY_AMOUNT,
                          UNLOADING_CHARGE, OTHER_CHARGES, SERVICE_TAX, COD_AMOUNT, ODA_CHARGE, HANDLING_CHARGE, FOHV_CHARGE, COD_CHARGE, DOCUMENTATION_CHARGE, GREEN_TAX, TO_PAY_CHARGE, FUEL_SURCHARGE, MANAGEMENT_FEE]
  TOTALABLE_ATTRIBUTES = NUMERIC_ATTRIBUTES + [CONSIGNMENT_WEIGHT, CONSIGNMENT_WEIGHT_MEASURE, CONSIGNMENT_VOLUME, CONSIGNMENT_VOLUME_MEASURE, PICKUP_ATTEMPT_COUNT, DELIVERY_ATTEMPT_COUNT]

  ETC_ATTRIBUTES       = [ACTUAL_DISPATCH_DATE, ACTUAL_DISPATCH_TIME]

  # ALL_ATTRIBUTES    = REPORT_ATTRIBUTES + ITEM_ATTRIBUTES


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    log_time "initialization" do 
      attributes.each do |k, v|
        send "#{k}=", v
      end
      #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
      selected_columns.select! { |x| x.strip.length > 0 }
      @should_print_detailed_report =  (selected_columns - NON_DETAILED_ATTRIBUTES ).present? ? true : false
      if @should_print_detailed_report   == true
        if selected_columns.include?("actual_dispatch_date") || selected_columns.include?("actual_dispatch_time")
        @ordered_keys = DETAILED_ATTRIBUTES + ETC_ATTRIBUTES
        else
        @ordered_keys = DETAILED_ATTRIBUTES
        end
      else
        @ordered_keys = NON_DETAILED_ATTRIBUTES
      end

      ############
      @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
      @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
      ############
      @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
      @end_date_plus_one = (@end_date).to_date

      current_company = Company.find(@current_company_id)
      @user_location = user.facility
      @provided_services_and_options = Hash.new
      current_company.provided_service_options.includes(provided_service: :service).map{|ps| @provided_services_and_options[ps.id] = [ps.name, ps.provided_service.name] }
  
  
    end 

    log_time "REPORT Preparation complete" do 
      prepare_report(@user_location)
    end
  end

  def prepare_report(user_location)

    @record_array = []
    @delivered_consignments = 'true' if @created_consignments != 'true' && @dispatched_consignments != 'true' && @delivered_consignments != 'true' && 
    @lost_consignments != 'true' && @unclaimed_consignments != 'true' && @request_rto != 'true' && @rto != 'true' && 
    @canceled != 'true' && @split != 'true'

    states = []
    states += [Lr::CREATED, Lr::PICKUP_RECORDED] if @created_consignments == 'true'
    states += [Lr::DISPATCHED] if @dispatched_consignments == 'true'
    states += [Lr::DELIVERED] if @delivered_consignments == 'true'
    states += [Lr::LOST_GOODS] if @lost_consignments == 'true'
    states += [Lr::UNCLAIMED_GOODS] if @unclaimed_consignments == 'true'
    states += [Lr::REQUEST_RTO] if @request_rto == 'true'
    states += [Lr::RTO] if @rto == 'true'
    states += [Lr::CANCELED] if @canceled == 'true'
    states += [Lr::SPLIT] if @split == 'true'

    states_str = states.map { |state| "'#{state}'" }.join(', ')


    conditions = "service_provider_id = ? AND state in (#{states_str}) "
    values = [@current_company_id.to_i]
    if @shipper_ids.present? && @shipper_ids.flatten.reject(&:empty?).present?
      conditions << " AND shipper_id in (?)"
      values << @shipper_ids.flatten.reject(&:empty?).map(&:to_i)
    else
      conditions << " AND shipper_id in (?)"
      values << (Company.find_by_id(@current_company_id.to_i).try(:primary_customer_ids).to_a + [Company.consumer_company.try(:id), @current_company_id.to_i]).flatten.compact.uniq
    end

    if @consignor_facility_name.present? and @consignor_company_id.present?
      conditions << " AND consignor_company_id = ? AND consignor_address_id = ?"
      values <<  @consignor_company_id.to_i
      values << @consignor_address_id.to_i
    end

    if @consignee_facility_name.present? and @consignee_company_id.present?
      conditions << " AND consignee_company_id = ? AND consignee_address_id = ?"
      values <<  @consignee_company_id.to_i
      values << @consignee_address_id.to_i
    end

    if @pickup_branch_is_user_location == 'yes'
      conditions << " AND serving_facility_at_origin_id = ?"
      values << user_location.id
    elsif @pickup_branch.present?
      conditions << " AND serving_facility_at_origin_id = ?"
      values << @pickup_branch.to_i
    end

    if @delivery_branch_is_user_location == 'yes'
      conditions << " AND serving_facility_at_destination_id = ?"
      values << user_location.id
    elsif @delivery_branch.present?
      conditions << " AND serving_facility_at_destination_id = ?"
      values << @delivery_branch.to_i
    end

    if @current_location_is_user_location == 'yes'
      conditions << " AND current_location_facility_id = ?"
      values << user_location.id
    elsif @current_location.present?
      conditions << " AND current_location_facility_id = ?"
      values << @current_location.to_i
    end

    if @date_type == DeliveryReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.end_of_day
    elsif @date_type == DeliveryReportForm::DELIVERY_RECORDED_DATE
      conditions << " AND exists (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id AND created_at BETWEEN ? AND ?)"
      values << Event::DELIVERED
      values << TransportOrder.to_s
      values << @start_date.midnight
      values << @end_date_plus_one.end_of_day
    elsif @date_type == DeliveryReportForm::READY_FOR_PICKUP_DATE
      conditions << " AND ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.end_of_day
    elsif @date_type == DeliveryReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.end_of_day
    elsif @date_type == DeliveryReportForm::CREATED_DATE
      conditions << " AND created_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.end_of_day
    end

    if @invoice_status == DeliveryReportForm::INVOICED
      conditions << " AND (invoice_id is not null AND exists (select '1' from invoices where id = transport_orders.invoice_id AND status = ?))"
      values << Invoice::SUBMITTED
    elsif @invoice_status == DeliveryReportForm::UNINVOICED
      conditions << " AND (invoice_id is null OR exists (select '1' from invoices where id = transport_orders.invoice_id AND status NOT IN (?)))"
      values << Invoice::SUBMITTED
    end

    if [DeliveryReportForm::PICKUP, DeliveryReportForm::DELIVERY].include?(@attempted) || @consignment_type.present?
      conditions << " AND (exists (select '1' from transport_order_extensions where transport_order_id = transport_orders.id"

      if [DeliveryReportForm::PICKUP, DeliveryReportForm::DELIVERY].include?(@attempted)
        conditions << (@attempted == DeliveryReportForm::DELIVERY ? " AND delivery_attempt_count >= ?" : " AND pickup_attempt_count >= ?")
        values << @number_of_attempt.to_i
      end

      if @consignment_type.present?
        conditions << " AND consignment_type = ?"
        values << @consignment_type
      end

      conditions << "))"
    end

    if @service_id.present?
      conditions << " AND service_id = ?"
      values << @service_id.to_i
    end

    if @provided_service_option_id.present?
      conditions << " AND provided_service_option_id = ?"
      values << @provided_service_option_id.to_i
    end

    if @ref1.present?
      conditions << " AND ref1 = ?"
      values <<  @ref1
    end

    if @ref2.present?
      conditions << " AND ref2 = ?"
      values <<  @ref2
    end

    if @reason_for_delay_code_id.present?
      conditions << " AND reason_for_delay_code_id = ?"
      values <<  @reason_for_delay_code_id.to_i
    end

    if @delayed_by_eta == DeliveryReportForm::DELAYED_BY_CURRENT_ETA
      conditions << " AND ((state = ? and current_eta < delivered_at) or (state != 'delivered' and current_eta < ?))"
      values << Lr::DELIVERED
      values << Time.current
    elsif @delayed_by_eta == DeliveryReportForm::DELAYED_BY_ORIG_ETA
      conditions << " AND ((state = ? and original_eta < delivered_at) or (state != 'delivered' and original_eta < ?))"
      values << Lr::DELIVERED
      values << Time.current
    end

    if @cod_consignments == 'true'
      ss_ids = SpecialService.where(name: "COD").select('id').map(&:id)
      conditions << " AND (exists (select '1' from special_service_lines where requestable_id = transport_orders.id AND requestable_type = 'TransportOrder' AND special_service_id in (?) UNION select '1' from special_service_lines where requestable_id = transport_orders.outsourced_from_lr_id AND requestable_type = 'TransportOrder' AND special_service_id in (?)))"
      values << ss_ids
      values << ss_ids
    end

    if @cod_payment_mode.present?
      conditions << " AND (exists (select '1' from cod_payments where transport_order_id = transport_orders.id AND payment_mode = ? UNION select '1' from cod_payments where transport_order_id = transport_orders.outsourced_from_lr_id AND payment_mode = ?))"
      values << @cod_payment_mode
      values << @cod_payment_mode
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
    if totalable_columns.present? && totalable_columns.size > 0
      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
    end

    batch_counter = 1
    relations_to_preload = [:events, :consignment_invoice, :holds,{:outsourced_from_lr => [:holds, :consignment_invoice]} ,:consignee_address  ]
    if @should_print_detailed_report == true
         relations_to_preload = [:events,  {:procurement_request => [:challans , :lrs , :transport_orders]}, :lr_contents, :provided_service, {:secondary_transport_orders => [:provided_service, :service_provider]}, :service_provider, :shipper, :consignor_company, :consignee_company, :creator, :outsourced_from_lr, :serving_facility_at_origin, :serving_facility_at_destination, :reason_for_delay_code, :consignor_address, :consignee_address, :charge_line_items , :vehicle, :truck_category]
        #relations_to_preload.push :charge_line_items,:vehicle,:truck_category, {lr_contents: {product: :product_category}}
    else
        relations_to_preload = [:events,  {:procurement_request => [:challans , :lrs , :transport_orders]}, :provided_service, {:secondary_transport_orders => [:provided_service, :service_provider]}, :service_provider, :consignor_company, :consignee_company, :outsourced_from_lr, :serving_facility_at_origin, :serving_facility_at_destination, :consignor_address, :consignee_address ]
    end
    relations_to_preload.push(:attachments) if selected_columns.include?(POD_DOCUMENT_ATTACHED) || selected_columns.include?(POD_DOCUMENT_TYPE)
    log_time "Processing Batches" do
      lr_ids = Lr.where(*cond_array).select(:id).map(&:id).sort
      lr_ids.each_slice(400) do |batch|
        _consignments = Lr.where(id: batch).preload(relations_to_preload).all
  
        log_time "Processing Batch #{batch_counter}" do
  
          batch_counter = batch_counter + 1 
          if @pod_status == DeliveryReportForm::WITH_POD
            consignments = _consignments.select do |c|
              c.pod_received?
            end
          elsif @pod_status == DeliveryReportForm::WITHOUT_POD
            consignments = _consignments.select do |c|
              !c.pod_received?
            end
          else
            consignments = _consignments
          end

          consignments = consignments.select{|c| c.primary_lr_value_of(:payment_mode) == @payment_mode} if @payment_mode.present?
    
          consignments.each do |c|
            ############
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            ############
            # consignment_dispatch_or_ready_for_pickup_date = c.loading_finished_at || c.ready_for_pickup_at || c.created_at
            consignment_dispatch_or_pickup_recorded_date = c.dispatch_event_occurred_at || c.loading_finished_at
            consignment_pickup_ready_date = c.ready_for_pickup_at || c.created_at
            consignment_permit_hold_removed_at = c.permit_hold_removed_at
            consignment_material_hold_removed_at = c.material_hold_removed_at

            dispatch_date = nil
            if consignment_dispatch_or_pickup_recorded_date.present?
              dispatch_date = consignment_dispatch_or_pickup_recorded_date
            elsif consignment_pickup_ready_date.present?
              dispatch_date = consignment_pickup_ready_date
            end

            delivery_date = c.delivered_at
            if delivery_date.present? and dispatch_date > delivery_date
              dispatch_date = delivery_date
            end

            record_obj[CONSIGNMENT_NUMBER] = c.number
            record_obj[CONSIGNMENT_STATUS] = c.state
            record_obj[REFERENCE_NUMBER]   = c.invoice_number
            record_obj[REFERENCE_1]        = c.ref1
            record_obj[REFERENCE_2] = c.ref2
            record_obj[INVOICE_ID] = c.invoice_id
            record_obj[INVOICE_STATUS]   = c.invoice_status
            record_obj[CONSIGNMENT_WEIGHT] = c.weight
            record_obj[CONSIGNMENT_WEIGHT_MEASURE] = c.weight_measure
            record_obj[CONSIGNMENT_VOLUME] = c.volume
            record_obj[CONSIGNMENT_VOLUME_MEASURE] = c.volume_measure
            record_obj[VOLUMETRIC_WEIGHT] = c.volumetric_weight
            record_obj[VOLUMETRIC_WEIGHT_MEASURE] = c.volumetric_weight_input_measure
            record_obj[CHARGEABLE_WEIGHT] = c.chargable_weight
            record_obj[CHARGEABLE_WEIGHT_MEASURE] = c.weight_measure
            record_obj[CONSIGNEE_COMPANY_NAME] = c.consignee_company_name
            record_obj[CONSIGNOR_COMPANY_NAME] = c.consignor_company_name
            record_obj[CONSIGNOR_FACILITY_NAME] = c.consignor_address_name
            record_obj[CONSIGNEE_FACILITY_NAME] = c.consignee_address_name
            record_obj[CONSIGNOR_FACILITY_CODE] = c.consignor_address_code
            record_obj[CONSIGNEE_FACILITY_CODE] = c.consignee_address_code
            record_obj[CURRENT_ETA]     = get_datetime(c.current_eta)
            record_obj[CURRENT_ETA_DATE]= get_date(c.current_eta)
            record_obj[ORIG_ETA]        = get_datetime(c.publish_original_eta)
            record_obj[ORIG_ETA_DATE]   = get_date(c.publish_original_eta)
            record_obj[PROVISIONAL_ETA] = get_datetime(c.original_eta)
            record_obj[PROVISIONAL_ETA_DATE]        = get_date(c.original_eta)
            record_obj[REQUEST_CREATION_DATE]       = get_date(consignment_pickup_ready_date)
            record_obj[REQUEST_CREATION_DATE_TIME]  = get_datetime(consignment_pickup_ready_date)
            record_obj[EXPECTED_PICKUP_DATE]        = get_datetime(c.pickup_expected_at)
			      record_obj[PERMIT_HOLD_REMOVED_AT]      = get_datetime(consignment_permit_hold_removed_at)
			      record_obj[MATERIAL_HOLD_REMOVED_AT]    = get_datetime(consignment_material_hold_removed_at)
			      record_obj[CONSIGNEE_CITY]           = c.consignee_city.present? ? c.consignee_city : c.consignee_address.try(:city)
            record_obj[CONSIGNEE_PIN]            = c.try(:consignee_pin)
             
			      record_obj[DELIVERY_RECORDED_DATE] = get_datetime(c.delivery_event_recorded_at) if c.delivery_event_recorded_at.present?
			
			      record_obj[TOTAL_PACKAGE_QUANTITY] = c.number_of_packages
			
			      record_obj[POD_COPY_RECEIVED] = (c.delivered? || c.rto? || c.split?) && c.pod_received? ? 'Yes' : 'No' if selected_columns.include?(POD_COPY_RECEIVED)
            record_obj[EPOD_COPY_RECEIVED] = (c.delivered? || c.rto? || c.split?) && c.epod_received? ? 'Yes' : 'No' if selected_columns.include?(EPOD_COPY_RECEIVED)
			      record_obj[POD_DOCUMENT_ATTACHED] = (c.delivered? || c.rto? || c.split?) && c.contains_pod? ? 'Yes' : 'No' if selected_columns.include?(POD_DOCUMENT_ATTACHED)
			      record_obj[POD_DOCUMENT_TYPE] = (c.delivered? || c.rto? || c.split?) ? c.pod_document_type : "" if selected_columns.include?(POD_DOCUMENT_TYPE)
            record_obj[NO_OF_TRIPS] = c.manifest_lrs.size if selected_columns.include?(NO_OF_TRIPS) && c.respond_to?(:manifest_lrs)
			
			      if @should_print_detailed_report == true
			        record_obj[CONSIGNMENT_SERVICE] = c.service_name
			        record_obj[CONSIGNMENT_SERVICE_OPTION] = c.provided_service_name
			        record_obj[INVOICE_VALUE] = c.consignment_value
			        record_obj[CONSIGNMENT_CREATION_DATE] = get_date(c.created_at)
			        record_obj[CONSIGNMENT_CREATION_TIME] = get_time(c.created_at)
			        record_obj[DISPATCH_DATE] = get_date(c.dispatch_date)
			        record_obj[DISPATCH_TIME] = get_time(c.dispatch_date)
              record_obj[DISPATCH_DATE_TIME] = get_datetime(c.dispatch_date)
			        record_obj[ACTUAL_DISPATCH_DATE] = get_date(c.dispatch_date) if selected_columns.include?(ACTUAL_DISPATCH_DATE)
			        record_obj[ACTUAL_DISPATCH_TIME] = get_time(c.dispatch_date) if selected_columns.include?(ACTUAL_DISPATCH_TIME)
              record_obj[CUSTOMER_ORIG_ETA] = get_datetime(c.master_lr.try(:publish_original_eta))
			        record_obj[REQUEST_CREATION_TIME]       = get_time(consignment_pickup_ready_date)
              record_obj[TRIP_REFERENCE]  = c.last_delivery_lane_manifest.try(:reference_number) if selected_columns.include?(TRIP_REFERENCE)
              record_obj[INVOICE_DATE]  = c.try(:consignment_invoice_dates) if selected_columns.include?(INVOICE_DATE)
              record_obj[TRIP_TYPE]       = c.last_delivery_lane_manifest.try(:procurement_type) if selected_columns.include?(TRIP_TYPE)
              record_obj[WEIGHT_PER_CFT] = (c.display_weight_per_cft ).to_f if selected_columns.include?('weight_per_cft')
              record_obj[EXPECTED_PICKUP_TIME]        = get_time(c.pickup_expected_at)
              record_obj[PICKUP_TIME]                 = get_datetime(c.loading_finished_at)
              record_obj[LR_NOTES]  = c.notes
              record_obj[LAST_EVENT_DATE]  = get_datetime(c.last_event_at)
              record_obj[LAST_EVENT_TYPE]  = c.try(:transport_order_extension).try(:last_event_type)
              record_obj[LAST_EVENT_DESCRIPTION]  = c.try(:transport_order_extension).try(:last_event_description)
              record_obj[HAS_COMPUTE_CHARGE] = c.try(:transport_order_extension).present? ? c.transport_order_extension.compute_charges.to_s.titleize : 'False'
              record_obj[PICKUP_ATTEMPT_COUNT]  = c.try(:transport_order_extension).try(:pickup_attempt_count).to_i
              record_obj[DELIVERY_ATTEMPT_COUNT]  = c.try(:transport_order_extension).try(:delivery_attempt_count).to_i
              record_obj[DELIVERED_THROUGH]  = c.try(:transport_order_extension).try(:delivered_through)
              record_obj[SHIPPER_CODE]  = c.try(:shipper).try(:code)
              record_obj[ORIGINAL_SHIPPER_CODE]         = c.original_shipper.try(:code) if selected_columns.include?('original_shipper_code')
              record_obj[PICKUP_ATTEMPT_REASON]  = CategoryCode.find_by_id(c.try(:transport_order_extension).try(:pickup_attempt_reason_code_id)).try(:name)
              record_obj[DELIVERY_ATTEMPT_REASON] = CategoryCode.where(id: c.try(:transport_order_extension).try(:delivery_attempt_reason_code_id)).last.try(:name) if selected_columns.include?(DELIVERY_ATTEMPT_REASON)
              record_obj[PICKEDUP_THROUGH] = c.try(:transport_order_extension).try(:pickedup_through) if selected_columns.include?(PICKEDUP_THROUGH)
              record_obj[RTO_REQUESTED_DATE] = get_date(c.rto_requested_at) if selected_columns.include?(RTO_REQUESTED_DATE)
              record_obj[RTO_REQUESTED_TIME] = get_time(c.rto_requested_at) if selected_columns.include?(RTO_REQUESTED_TIME)
              record_obj[SPLIT_RECORDED_DATE] = get_date(c.split_recorded_at) if selected_columns.include?(SPLIT_RECORDED_DATE)
              record_obj[SPLIT_RECORDED_TIME] = get_time(c.split_recorded_at) if selected_columns.include?(SPLIT_RECORDED_TIME)
              record_obj[RTO_RECORDED_DATE] = get_date(c.rto_recorded_at) if selected_columns.include?(RTO_RECORDED_DATE)
              record_obj[RTO_RECORDED_TIME] = get_time(c.rto_recorded_at) if selected_columns.include?(RTO_RECORDED_TIME)
              if selected_columns.include?(CONSIGNEE_CATEGORY)
                destination_facility_category_id = c.destination_facility_category_id
                if destination_facility_category_id.present?
                  record_obj[CONSIGNEE_CATEGORY] = CategoryCode.find_by_id(destination_facility_category_id).try(:name)
                else
                  record_obj[CONSIGNEE_CATEGORY] = ''
                end
              end

              if selected_columns.include?(CONSIGNOR_CATEGORY)
                origin_facility_category_id = c.origin_facility_category_id
                if origin_facility_category_id.present?
                  record_obj[CONSIGNOR_CATEGORY] = CategoryCode.find_by_id(origin_facility_category_id).try(:name)
                else
                  record_obj[CONSIGNOR_CATEGORY] = ''
                end
              end
              record_obj[DELIVERY_DATE_TIME] = get_datetime(delivery_date)
              record_obj[DELIVERY_DATE]  = get_date(delivery_date)
              record_obj[DELIVERY_TIME]  = get_time(delivery_date)
              record_obj[DELIVERED_TO]   = c.delivered_to_contact_name
              record_obj[DELIVERY_NOTES] = c.delivery_notes
              record_obj[INDENT_BOOKING_DATE] =  get_date(c.request.try(:request_booked_date)) if selected_columns.include?(INDENT_BOOKING_DATE) && c.request.try(:requestable).nil?
              record_obj[INDENT_BOOKING_TIME] =  get_date(c.request.try(:request_booked_date)) if selected_columns.include?(INDENT_BOOKING_TIME) && c.request.try(:requestable).nil?
              record_obj[INDENT_BOOKING_DATE_TIME] =  get_datetime(c.request.try(:request_booked_date)) if selected_columns.include?(INDENT_BOOKING_DATE_TIME) && c.request.try(:requestable).nil?

              # delivery_feedback_event     = c.events.find(:last, :conditions => ["event_type = '#{Event::DELIVERY_FEEDBACK}'"])
              delivery_feedback_event     = c.events.detect{ |e|  e.event_type  == Event::DELIVERY_FEEDBACK }
              record_obj[DELIVERY_FEEDBACK] = delivery_feedback_event.description if delivery_feedback_event.present?
    
              record_obj[CONSIGNEE_NAME]           = c.consignee_name
              record_obj[CONSIGNEE_ADDRESS]        = c.consignee_address_text
              record_obj[CONSIGNEE_PHONE]          = c.consignee_phone.present? ? "\"#{c.consignee_phone}\"" : "\"#{c.consignee_address.try(:phone_number)}\""
    
              record_obj[CONSIGNOR_NAME]           = c.consignor_name
              record_obj[CONSIGNOR_ADDRESS]        = c.consignor_address_text
              record_obj[CONSIGNOR_CITY]           = c.consignor_city.present? ? c.consignor_city : c.consignor_address.try(:city)
              record_obj[CONSIGNOR_PIN]            = c.try(:consignor_pin)
              record_obj[CONSIGNOR_PHONE]          = c.consignor_phone.present? ? "\"#{c.consignor_phone}\"" : "\"#{c.consignor_address.try(:phone_number)}\""
    
              record_obj[ORIGIN_STATE]             = c.consignor_state.present? ? c.consignor_state : c.consignor_address.try(:state)
              record_obj[DESTINATION_STATE]        = c.consignee_state.present? ? c.consignee_state : c.consignee_address.try(:state)
              record_obj[POD_COPY_RECEIVED_DATE]   = get_datetime(c.pod_received_event_occurred_at) if c.delivered? && selected_columns.include?(POD_COPY_RECEIVED_DATE) && c.pod_received_event_occurred_at.present? 
              record_obj[EPOD_COPY_RECEIVED_DATE]  = get_datetime(c.epod_received_event_occurred_at) if c.delivered? && selected_columns.include?(EPOD_COPY_RECEIVED_DATE) && c.epod_received_event_occurred_at.present? 
              record_obj[CONSIGNMENT_CREATED_BY]   = c.creator.try(:name)
              record_obj[REACHED_DESTINATION]      = get_datetime(c.vehicle_arrived_at_destination_at.presence || c.secondary_transport_order.try(:vehicle_arrived_at_destination_at))
              record_obj[REASON_FOR_DELAY]          = c.reason_for_delay
              record_obj[DELIVERY_REFERENCE_1]      = c.delivery_ref1
              record_obj[DELIVERY_REFERENCE_1_TYPE] = c.delivery_ref1_type
              record_obj[DELIVERY_REFERENCE_2]      = c.delivery_ref2
              record_obj[DELIVERY_REFERENCE_2_TYPE] = c.delivery_ref2_type
              record_obj[SHIPPER]                  = c.shipper_name
              record_obj[ORIGINAL_SHIPPER]         = c.original_shipper_name if selected_columns.include?('original_shipper')
              record_obj[PICKUP_BRANCH]            = c.serving_facility_at_origin.try(:name)
              record_obj[DELIVERY_BRANCH]          = c.serving_facility_at_destination.try(:name)
              record_obj[CURRENT_LOCATION]         = c.tracking_status if selected_columns.include?('current_location')
              record_obj[CONSIGNMENT_TYPE]         = c.try(:transport_order_extension).try(:consignment_type) if selected_columns.include?('consignment_type')
              record_obj[PAYMENT_MODE]             = c.payment_mode.try(:titleize)
              record_obj[ORIGINAL_PAYMENT_MODE]    = c.original_payment_mode
              record_obj[ORIGINAL_TO_PAY_AMOUNT]   = c.to_pay_amount
              record_obj[COD_PAYMENT_MODE]         = c.cod.try(:payment_mode)
              record_obj[COD_PAYMENT_REF1]         = c.cod.try(:ref1)
              record_obj[COD_PAYMENT_REF1_NAME]    = c.cod.try(:ref1_name)
              record_obj[COD_PAYMENT_REF2]         = c.cod.try(:ref2)
              record_obj[COD_PAYMENT_REF2_NAME]    = c.cod.try(:ref2_name)
              record_obj[DELIVERY_RECORD_BY]       = c.events.select{|ev| ev.event_type == "DELIVERED"}.last.try(:creator).try(:name) if selected_columns.include?(DELIVERY_RECORD_BY)
              record_obj[COD_AMOUNT]               = number_to_currency(c.cod_amount)
              record_obj[TOTAL_CHARGE]         = number_to_currency(c.charges.map{|name, value| value.to_f}.sum)
              record_obj[FREIGHT_CHARGE]       = number_to_currency(c.charges[RatingRule::FREIGHT_CHARGE]) if selected_columns.include?('base_freight_charge')
              record_obj[DETENTION_CHARGE]     = number_to_currency(c.charges[RatingRule::DETENTION_CHARGE]) if selected_columns.include?('detention_charge')
              record_obj[LR_CHARGE]            = number_to_currency(c.charges[AdditionalCharges::ROAD_LR_CHARGE[:description]]) if selected_columns.include?('lr_charge')
              record_obj[ROAD_DROP_CHARGE]     = number_to_currency(c.charges[AdditionalCharges::ROAD_DROP_CHARGE[:description]]) if selected_columns.include?('delivery_charge')
              record_obj[MISCELLANIOUS_CHARGE] = number_to_currency(c.charges[AdditionalCharges::MISCELLANEOUS_CHARGE[:description]]) if selected_columns.include?('miscellaneous_charge')
              record_obj[LOADING_CHARGE]       = number_to_currency(c.charges[AdditionalCharges::LOADING_CHARGE[:description]]) if selected_columns.include?('loading_charge')
              record_obj[UNLOADING_CHARGE]     = number_to_currency(c.charges[AdditionalCharges::UNLOADING_CHARGE[:description]]) if selected_columns.include?('unloading_charge')
              record_obj[SERVICE_TAX]          = number_to_currency(c.service_tax) if selected_columns.include?('service_tax')
              record_obj[GREEN_TAX]            = number_to_currency(c.charges[AdditionalCharges::GREEN_TAX_CHARGE[:description]]) if selected_columns.include?('green_tax')
              record_obj[MANAGEMENT_FEE]       = number_to_currency(c.charges[AdditionalCharges::MANAGEMENT_FEE[:description]]) if selected_columns.include?('management_fee')
              record_obj[TO_PAY_CHARGE]        = number_to_currency(c.charges[AdditionalCharges::TO_PAY_CHARGE[:description]]) if selected_columns.include?('to_pay_charge')
              record_obj[FUEL_SURCHARGE]       = number_to_currency(c.charges[AdditionalCharges::FUEL_SURCHARGE[:description]]) if selected_columns.include?('fuel_surcharge')
              record_obj[ODA_CHARGE]           = number_to_currency(c.charges[AdditionalCharges::ODA_CHARGE[:description]]) if selected_columns.include?('oda_charge')
              record_obj[HANDLING_CHARGE]      = number_to_currency(c.charges[AdditionalCharges::HANDLING_CHARGE[:description]]) if selected_columns.include?('handling_charge')
              record_obj[FOHV_CHARGE]          = number_to_currency(c.charges[AdditionalCharges::FOHV_CHARGE[:description]]) if selected_columns.include?('fohv_charge')
              record_obj[DOCUMENTATION_CHARGE] = number_to_currency(c.charges[AdditionalCharges::DOCUMENTATION_CHARGE[:description]]) if selected_columns.include?('documentation_charge')
              record_obj[COD_CHARGE]           = number_to_currency(c.charges[AdditionalCharges::COD_CHARGE[:description]]) if selected_columns.include?('cod_charge')
              record_obj[OTHER_CHARGES]        = number_to_currency(find_other_charge_by(record_obj[TOTAL_CHARGE], [record_obj[FREIGHT_CHARGE], record_obj[DETENTION_CHARGE], 
                                                                    record_obj[ROAD_DROP_CHARGE], record_obj[MISCELLANIOUS_CHARGE], record_obj[LOADING_CHARGE], record_obj[UNLOADING_CHARGE],
                                                                    record_obj[SERVICE_TAX], record_obj[ODA_CHARGE], record_obj[HANDLING_CHARGE], record_obj[FOHV_CHARGE], record_obj[COD_CHARGE], record_obj[DOCUMENTATION_CHARGE], record_obj[GREEN_TAX], record_obj[TO_PAY_CHARGE], record_obj[FUEL_SURCHARGE], record_obj[MANAGEMENT_FEE], record_obj[LR_CHARGE]]))

              record_obj[DELIVERED_BY_COMPANY] = c.delivery_ba.try(:name) if selected_columns.include?('delivered_by_company')

              if ['item_description', 'item_name', 'item_category'].select{|col| selected_columns.include?(col)}.present? && c.display_lr_contents.present?
                product       = c.display_lr_contents.map { |lr_content| name = lr_content.product_name.to_s.split(":"); name.size == 2 ? name : [lr_content.product_name, lr_content.product.try(:name)] }
                product_name  = product.map(&:first).compact.join(', ')
                product_desc  = product.map{|p| p[0..-1]}.compact.join(', ')
                record_obj[ITEM_NAME]         = product_name
                record_obj[ITEM_DESCRIPTION]  = product_desc
                record_obj[ITEM_CATEGORY]     = c.display_lr_contents.map{|lc| lc.product.try(:product_category_name)}.compact.uniq.join(', ')
              end

              if (selected_columns & [VEHICLE_NUMBER, VEHICLE_TYPE, DRIVER_NUMBER, DRIVER_NAME, SEAL_NUMBERS, DELIVERY_VERIFICATION_NUMBER]).present?
                sec_to_r_d_l_m = c.sec_tro_or_last_delivery_lane_manifest
                record_obj[VEHICLE_NUMBER]  = sec_to_r_d_l_m.try(:vehicle).try(:registration_number) if selected_columns.include?(VEHICLE_NUMBER)
                record_obj[VEHICLE_TYPE]    = sec_to_r_d_l_m.try(:truck_category).try(:name) if selected_columns.include?(VEHICLE_TYPE)
                record_obj[DRIVER_NAME]     = sec_to_r_d_l_m.try(:driver_name) if selected_columns.include?(DRIVER_NAME)
                record_obj[DRIVER_NUMBER]   = sec_to_r_d_l_m.try(:driver_mobile_number) if selected_columns.include?(DRIVER_NUMBER)
                record_obj[SEAL_NUMBERS]    = sec_to_r_d_l_m.is_a?(Lr) ? sec_to_r_d_l_m.try(:seal_numbers).try(:join, ', ') : sec_to_r_d_l_m.try(:seal_number) if selected_columns.include?(SEAL_NUMBERS)
                record_obj[DELIVERY_VERIFICATION_NUMBER] = sec_to_r_d_l_m.is_a?(Lr) ? sec_to_r_d_l_m.try(:delivery_verification_code) : c.try(:delivery_verification_code) if selected_columns.include?(DELIVERY_VERIFICATION_NUMBER)
              end

              record_obj[TRIP_NUMBER]     = c.last_delivery_lane_manifest.try(:number) if selected_columns.include?(TRIP_NUMBER)
              record_obj[PO_NUMBER]       = c.try(:request).try(:number)
              record_obj[PO_ORDER_DATE]   = get_date(c.try(:request).try(:created_at))

            else
              record_obj[DELIVERY_DATE_TIME] = get_datetime(delivery_date)
            end

    
            record_obj[DELAYED_BY_ETA] = c.original_eta.present? ? (Time.current || c.delivered_at) > c.original_eta ? "Orig ETA" : 
                                         c.current_eta.present? ? (Time.current || c.delivered_at) > c.current_eta ? "Current ETA" : nil : nil : nil
    
            record_obj[DELIVERY_DATE_MINUS_DISPATCH_DATE] = (delivery_date.to_date - dispatch_date.to_date).to_i if dispatch_date.present? && delivery_date.present?
    
            record_obj[DELAY_DAYS] = (delivery_date.to_date - c.original_eta.to_date ).to_i if c.original_eta.present? && delivery_date.present?
            record_obj[EWAY_BILL_DETAILS] = c.eway_bill_details if selected_columns.include?(EWAY_BILL_DETAILS)
            
            log_time "add_report_obj_for_selected_col_to_record_array record_obj" do 
              add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
            end
    
            if totalable_columns.present? && totalable_columns.size > 0
              log_time "generate totals" do 
                totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += (@record_array.last[totalable_column].is_a?(String) ? 
                                        @record_array.last[totalable_column].gsub(',','').to_f : @record_array.last[totalable_column].to_f) if total_record_obj.respond_to?("#{totalable_column}=") }
              end
            end
          end
        end
      end
    end

    log_time "sort_report" do 
      sort_report(@record_array) unless @record_array.empty?
    end
    if totalable_columns.present? && totalable_columns.size > 0
      log_time "add_report_obj_for_selected_col_to_record_array total_record_obj" do 
        add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
      end
    end

    log_time "Delivery Report, Number of records: #{@record_array.size}"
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

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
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
