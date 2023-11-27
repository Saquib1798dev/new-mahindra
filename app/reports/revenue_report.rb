require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class RevenueReport
  include AdditionalCharges
  attr_accessor *RevenueReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  TRIP_NUMBER             = 'trip_number'
  TRIP_LR_NUMBERS         = 'trip_lr_numbers'
  LR_NUMBER               = 'lr_/vo_number'
  AVO_NUMBER              = 'dedicated_vehicle_order_number'
  LANE_NAME               = 'lane_name'
  SHIPPER_COMPANY_NAME    = 'shipper_company_name'
  CONSIGNOR_COMPANY_NAME  = 'consignor_company_name'
  CONSIGNOR_FACILITY_NAME = 'consignor_facility_name'
  CONSIGNOR_FACILITY_CODE = 'consignor_facility_code'
  ORIGIN_CITY             = 'origin_city'
  ORIGIN_STATE            = 'origin_state'
  CONSIGNEE_COMPANY_NAME  = 'consignee_company_name'
  CONSIGNEE_FACILITY_NAME = 'consignee_facility_name'
  CONSIGNEE_FACILITY_CODE = 'consignee_facility_code'
  DESTINATION_CITY        = 'destination_city'
  DESTINATION_STATE       = 'destination_state'
  PICKUP_BRANCH           = 'pickup_branch'
  DELIVERY_BRANCH         = 'delivery_branch'
  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DISPATCH_DATE           = 'dispatch_date'
  DELIVERY_DATE           = 'delivery_date'
  FREIGHT_CHARGE          = 'base_freight_charge'
  LOADING_CHARGE          = 'loading_charge'
  UNLOADING_CHARGE        = 'unloading_charge'
  OTHER_CHARGES           = 'other_charges'
  TOTAL_CHARGE            = 'total_charge'
  TOLL_CHARGES            = 'toll_charges'
  SERVICE_TAX             = 'service_tax'
  INVOICE_NUMBER          = 'invoice_number'
  INVOICE_STATUS          = 'invoice_status'
  VEHICLE_NUMBER          = 'vehicle_number'
  TRUCK_TYPE              = 'vehicle_type'
  LR_CHARGE               = 'lr_charge'
  ROV_CHARGE              = 'rov_charge'
  ODA_CHARGE              = 'oda_charge'
  HANDLING_CHARGE         = 'handling_charge'
  ADDITIONAL_STOP_CHARGE  = 'additional_stop_charge'
  SERVICE_OPTION          = 'service_option'
  TRIP_REF_NUMBER         = 'trip_customer_ref_number'
  INDENT_REFERENCE_NUMBER = 'indent_reference_number'
  INVOICE_DATE            = 'invoice_date'
  SPOT_VEHICLE            = 'spot_vehicle'

  SELECTED_ATTRIBUTES     = [LR_NUMBER, AVO_NUMBER, TRIP_NUMBER, SHIPPER_COMPANY_NAME, CONSIGNOR_COMPANY_NAME, ORIGIN_CITY, ORIGIN_STATE, CONSIGNEE_COMPANY_NAME, DESTINATION_CITY, 
                            DESTINATION_STATE, READY_FOR_PICKUP_DATE, DISPATCH_DATE, DELIVERY_DATE, FREIGHT_CHARGE, LOADING_CHARGE, TOLL_CHARGES, UNLOADING_CHARGE, OTHER_CHARGES, SERVICE_TAX, TOTAL_CHARGE,
                            CONSIGNOR_FACILITY_NAME, CONSIGNOR_FACILITY_CODE, CONSIGNEE_FACILITY_NAME, CONSIGNEE_FACILITY_CODE, PICKUP_BRANCH, DELIVERY_BRANCH, LR_CHARGE, ROV_CHARGE, ODA_CHARGE, HANDLING_CHARGE, ADDITIONAL_STOP_CHARGE, SERVICE_OPTION, TRIP_REF_NUMBER]

  ALL_ATTRIBUTES          = [LR_NUMBER, AVO_NUMBER, TRIP_NUMBER, TRIP_LR_NUMBERS, SHIPPER_COMPANY_NAME, CONSIGNOR_COMPANY_NAME, ORIGIN_CITY, ORIGIN_STATE, CONSIGNEE_COMPANY_NAME, DESTINATION_CITY,
                            DESTINATION_STATE, READY_FOR_PICKUP_DATE, DISPATCH_DATE, DELIVERY_DATE, FREIGHT_CHARGE, LOADING_CHARGE, TOLL_CHARGES, UNLOADING_CHARGE, OTHER_CHARGES, SERVICE_TAX, TOTAL_CHARGE, LANE_NAME,
                            INVOICE_NUMBER, INVOICE_STATUS, VEHICLE_NUMBER, TRUCK_TYPE, CONSIGNOR_FACILITY_NAME, CONSIGNOR_FACILITY_CODE, CONSIGNEE_FACILITY_NAME, CONSIGNEE_FACILITY_CODE, PICKUP_BRANCH, DELIVERY_BRANCH, LR_CHARGE, ROV_CHARGE, ODA_CHARGE, HANDLING_CHARGE, ADDITIONAL_STOP_CHARGE, SERVICE_OPTION, TRIP_REF_NUMBER, INDENT_REFERENCE_NUMBER,
                            INVOICE_DATE, SPOT_VEHICLE]

  TOTALABLE_ATTRIBUTES    = [FREIGHT_CHARGE, LOADING_CHARGE, TOLL_CHARGES, UNLOADING_CHARGE, OTHER_CHARGES, SERVICE_TAX, TOTAL_CHARGE, LR_CHARGE, ROV_CHARGE, ODA_CHARGE, HANDLING_CHARGE, ADDITIONAL_STOP_CHARGE, SERVICE_OPTION]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    selected_columns.select! { |x| x.strip.length > 0 }
 
    @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @user_location = user.facility
    @current_company = user.employed_by

    log_time "initializtion done, prepare report now"
    prepare_report(@user_location)
    log_time "REPORT Preparation complete"
  end

  def prepare_report(user_location)

    @record_array = []

    conditions = " type != ? AND not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id )"
    conditions <<" AND service_provider_id = ? AND state != ?"
    values = [Challan.to_s, @current_company.id, TransportOrder::CANCELED]

    if @date_type == RevenueReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == RevenueReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryReportForm::READY_FOR_PICKUP_DATE
      conditions << " AND (CASE WHEN ( type in (?) ) THEN ready_for_pickup_at ELSE created_at END) BETWEEN ? AND ?"
      values << [Lr.to_s]
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    if @lr_or_trip_order == 'true' || @attached_vehicle_order == 'true'
      types = []
      types += [Lr.to_s, TripOrder.to_s, VehicleOrder.to_s] if @lr_or_trip_order == 'true'
      types += [AttachedVehicleOrder.to_s] if @attached_vehicle_order == 'true'

      types_str = types.map { |type| "'#{type}'" }.join(', ')
      conditions << " AND type in (#{types_str}) "
    end

    if @shipper_id.present?
      conditions << " AND shipper_id = ?"
      values << @shipper_id
    end

    if @provided_service_option_id.present?
      conditions << " AND provided_service_option_id = ?"
      values << @provided_service_option_id
    end

    if @exclude_submitted_invoice.to_s == 'true'
      conditions << " AND not exists (select '1' from invoices where status = ? and id = transport_orders.invoice_id )"
      values << Invoice::SUBMITTED
    end

    cond_array = [] << conditions
    cond_array = cond_array + values
     batch_counter = 1
     relations_to_preload = [{:procurement_request => :transport_orders}, {:secondary_transport_orders => :provided_service},:provided_service, :service_provider, :shipper, :invoice, :charge_line_items, :vehicle, :consignor_company, :consignee_company, :truck_category, :serving_facility_at_origin, :serving_facility_at_destination, :consignor_address, :consignee_address, :quote]
    log_time "Processing Batches" do
      transport_order_ids = TransportOrder.where(*cond_array).pluck(:id).sort
      transport_order_ids.each_slice(400) do |batch|
        log_time "Processing Batch #{batch_counter}" do
              batch_counter = batch_counter + 1
              transport_orders = TransportOrder.where(id: batch).preload(relations_to_preload).all

          @my_logger.info "############ TransportOrder size: #{transport_orders.size}"
          @my_logger.info "############ Selected TransportOrders: #{transport_orders.map { |to| to.id}.inspect}"

          total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
          end

          transport_orders.each do |to|
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

            if to.is_a?(TripOrder) && !to.lrs.size.zero? && @summary_by == RevenueReportForm::DETAILS

              to.lrs.each_with_index do |lr, index|

                record_obj[LR_NUMBER]               = lr.number
                record_obj[TRIP_NUMBER]             = to.try(:manifest).try(:number)
                record_obj[TRIP_LR_NUMBERS]         = nil if selected_columns.include?(TRIP_LR_NUMBERS)
                record_obj[TRIP_REF_NUMBER]         = to.try(:manifest).try(:reference_number)
                record_obj[AVO_NUMBER]              = ''
                record_obj[SHIPPER_COMPANY_NAME]    = lr.shipper_name
                record_obj[CONSIGNOR_COMPANY_NAME]  = lr.consignor_company_name
                record_obj[CONSIGNOR_FACILITY_NAME] = lr.consignor_facility_name
                record_obj[CONSIGNOR_FACILITY_CODE] = lr.consignor_facility_code
                record_obj[ORIGIN_CITY]             = lr.consignor_city
                record_obj[ORIGIN_STATE]            = lr.consignor_state
                record_obj[CONSIGNEE_COMPANY_NAME]  = lr.consignee_company_name
                record_obj[CONSIGNEE_FACILITY_NAME] = lr.consignee_facility_name
                record_obj[CONSIGNEE_FACILITY_CODE] = lr.consignee_facility_code
                record_obj[DESTINATION_CITY]        = lr.consignee_city
                record_obj[DESTINATION_STATE]       = lr.consignee_state
                record_obj[PICKUP_BRANCH]           = lr.serving_facility_at_origin.try(:name)
                record_obj[DELIVERY_BRANCH]         = lr.serving_facility_at_destination.try(:name)
                record_obj[READY_FOR_PICKUP_DATE]   = get_datetime(lr.ready_for_pickup_at)
                record_obj[DISPATCH_DATE]           = get_datetime(lr.dispatch_date)
                record_obj[DELIVERY_DATE]           = get_datetime(lr.delivered_at)
                record_obj[SERVICE_OPTION]          = lr.try(:provided_service_option).try(:name)

                record_obj[TOTAL_CHARGE]         = selected_columns.include?(TOTAL_CHARGE) && index == 0 ? number_to_currency(to.charges.map{|name, value| value.to_f}.sum) : 0.00
                record_obj[FREIGHT_CHARGE]       = selected_columns.include?(FREIGHT_CHARGE) && index == 0 ? number_to_currency(to.charges[RatingRule::FREIGHT_CHARGE]) : 0.00
                record_obj[TOLL_CHARGES]         = selected_columns.include?(TOLL_CHARGES) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::TOLL_CHARGE[:description]]) : 0.00
                record_obj[LOADING_CHARGE]       = selected_columns.include?(LOADING_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::LOADING_CHARGE[:description]]) : 0.00
                record_obj[UNLOADING_CHARGE]     = selected_columns.include?(UNLOADING_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::UNLOADING_CHARGE[:description]]) : 0.00
                record_obj[SERVICE_TAX]          = selected_columns.include?(SERVICE_TAX) && index == 0 ? number_to_currency(to.service_tax) : 0.00
                record_obj[LR_CHARGE]            = selected_columns.include?(LR_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::ROAD_LR_CHARGE[:description]]) : 0.00
                record_obj[ODA_CHARGE]           = selected_columns.include?(ODA_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::ODA_CHARGE[:description]]) : 0.00
                record_obj[ROV_CHARGE]           = selected_columns.include?(ROV_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::ROV_CHARGE[:description]]) : 0.00
                record_obj[HANDLING_CHARGE]      = selected_columns.include?(HANDLING_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::HANDLING_CHARGE[:description]]) : 0.00
                record_obj[ADDITIONAL_STOP_CHARGE] = selected_columns.include?(ADDITIONAL_STOP_CHARGE) && index == 0 ? number_to_currency(to.charges[AdditionalCharges::ADDITIONAL_STOP_CHARGE[:description]]) : 0.00
                record_obj[OTHER_CHARGES]        = selected_columns.include?(OTHER_CHARGES) && index == 0 ? number_to_currency(find_other_charge_by(record_obj[TOTAL_CHARGE], 
                                                                            [record_obj[FREIGHT_CHARGE], record_obj[TOLL_CHARGES], record_obj[LOADING_CHARGE], record_obj[UNLOADING_CHARGE],
                                                                            record_obj[SERVICE_TAX],record_obj[LR_CHARGE],record_obj[ODA_CHARGE],record_obj[ROV_CHARGE],record_obj[HANDLING_CHARGE], record_obj[ADDITIONAL_STOP_CHARGE]])) : 0.00

                if @should_print_detailed_report == true
                  record_obj[LANE_NAME]           = to.manifest.try(:lane_name)
                  record_obj[INVOICE_NUMBER]      = to.invoice.try(:display_invoice_number) if selected_columns.include?(INVOICE_NUMBER)
                  record_obj[INVOICE_STATUS]      = to.invoice.try(:status) if selected_columns.include?(INVOICE_STATUS)
                  record_obj[INVOICE_DATE]        = get_date(to.invoice.try(:invoice_date)) if selected_columns.include?(INVOICE_DATE)
                  record_obj[TRUCK_TYPE]          = to.manifest.try(:truck_category).try(:name)
                  record_obj[VEHICLE_NUMBER]      = to.manifest.try(:vehicle_number)
                end
                record_obj[SPOT_VEHICLE]          = y_or_n(to.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)

                record_obj[INDENT_REFERENCE_NUMBER] = to.indent_reference_number if selected_columns.include?(INDENT_REFERENCE_NUMBER) && to.is_a?(TripOrder)
                add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
              end
              @record_array.pop
            else

              _number = to.number if to.is_a?(Lr)
              _number = "VO #{to.number}" if to.is_a?(VehicleOrder)

              record_obj[LR_NUMBER]               = _number.presence
              record_obj[TRIP_NUMBER]             = to.try(:manifest).try(:number) if to.is_a?(TripOrder)
              record_obj[TRIP_LR_NUMBERS]         = to.respond_to?(:lrs) ? to.lrs.map(&:number).join(", ") : nil if selected_columns.include?(TRIP_LR_NUMBERS)
              record_obj[TRIP_REF_NUMBER]         = to.try(:manifest).try(:reference_number) if to.is_a?(TripOrder)
              record_obj[AVO_NUMBER]              = to.vehicle_number if to.is_a?(AttachedVehicleOrder)
              record_obj[SHIPPER_COMPANY_NAME]    = to.shipper_name
              record_obj[CONSIGNOR_COMPANY_NAME]  = to.consignor_company_name
              record_obj[CONSIGNOR_FACILITY_NAME] = to.respond_to?(:consignor_facility_name) ? to.consignor_facility_name : ''
              record_obj[CONSIGNOR_FACILITY_CODE] = to.respond_to?(:consignor_facility_code) ? to.consignor_facility_code : ''
              record_obj[ORIGIN_CITY]             = to.consignor_city
              record_obj[ORIGIN_STATE]            = to.consignor_state
              record_obj[CONSIGNEE_COMPANY_NAME]  = to.consignee_company_name
              record_obj[CONSIGNEE_FACILITY_NAME] = to.respond_to?(:consignee_facility_name) ? to.consignee_facility_name : ''
              record_obj[CONSIGNEE_FACILITY_CODE] = to.respond_to?(:consignee_facility_code) ? to.consignee_facility_code : ''
              record_obj[DESTINATION_CITY]        = to.consignee_city
              record_obj[DESTINATION_STATE]       = to.consignee_state

              record_obj[DISPATCH_DATE]           = get_datetime(to.dispatch_date || to.created_at)
              record_obj[PICKUP_BRANCH]           = to.serving_facility_at_origin.try(:name)
              record_obj[DELIVERY_BRANCH]         = to.serving_facility_at_destination.try(:name)
              record_obj[READY_FOR_PICKUP_DATE]   = get_datetime(to.ready_for_pickup_at)
              record_obj[DELIVERY_DATE]           = get_datetime(to.delivered_at)
              record_obj[SERVICE_OPTION]          = to.try(:provided_service_option).try(:name)

              record_obj[TOTAL_CHARGE]         = number_to_currency(to.charges.map{|name, value| value.to_f}.sum) if selected_columns.include?(TOTAL_CHARGE)
              record_obj[FREIGHT_CHARGE]       = number_to_currency(to.charges[RatingRule::FREIGHT_CHARGE]) if selected_columns.include?(FREIGHT_CHARGE)
              record_obj[TOLL_CHARGES]         = number_to_currency(to.charges[AdditionalCharges::TOLL_CHARGE[:description]]) if selected_columns.include?(TOLL_CHARGES)
              record_obj[LOADING_CHARGE]       = number_to_currency(to.charges[AdditionalCharges::LOADING_CHARGE[:description]]) if selected_columns.include?(LOADING_CHARGE)
              record_obj[UNLOADING_CHARGE]     = number_to_currency(to.charges[AdditionalCharges::UNLOADING_CHARGE[:description]]) if selected_columns.include?(UNLOADING_CHARGE)
              record_obj[SERVICE_TAX]          = number_to_currency(to.service_tax) if selected_columns.include?(SERVICE_TAX)
              record_obj[LR_CHARGE]       = number_to_currency(to.charges[AdditionalCharges::ROAD_LR_CHARGE[:description]]) if selected_columns.include?(LR_CHARGE)
              record_obj[ROV_CHARGE]       = number_to_currency(to.charges[AdditionalCharges::ROV_CHARGE[:description]]) if selected_columns.include?(ROV_CHARGE)
              record_obj[ODA_CHARGE]       = number_to_currency(to.charges[AdditionalCharges::ODA_CHARGE[:description]]) if selected_columns.include?(ODA_CHARGE)
              record_obj[HANDLING_CHARGE]       = number_to_currency(to.charges[AdditionalCharges::HANDLING_CHARGE[:description]]) if selected_columns.include?(HANDLING_CHARGE)
              record_obj[ADDITIONAL_STOP_CHARGE] = number_to_currency(to.charges[AdditionalCharges::ADDITIONAL_STOP_CHARGE[:description]]) if selected_columns.include?(ADDITIONAL_STOP_CHARGE)
              record_obj[OTHER_CHARGES]        = number_to_currency(find_other_charge_by(record_obj[TOTAL_CHARGE], [record_obj[FREIGHT_CHARGE], record_obj[TOLL_CHARGES], record_obj[LOADING_CHARGE], 
                                                                      record_obj[UNLOADING_CHARGE], record_obj[SERVICE_TAX],record_obj[LR_CHARGE],record_obj[ODA_CHARGE],record_obj[ROV_CHARGE],record_obj[HANDLING_CHARGE], record_obj[ADDITIONAL_STOP_CHARGE]])) if selected_columns.include?(OTHER_CHARGES)

              if @should_print_detailed_report == true
                record_obj[LANE_NAME]           = ''
                record_obj[INVOICE_NUMBER]      = to.invoice.try(:display_invoice_number) if selected_columns.include?(INVOICE_NUMBER)
                record_obj[INVOICE_STATUS]      = to.invoice.try(:status) if selected_columns.include?(INVOICE_STATUS)
                record_obj[INVOICE_DATE]        = get_date(to.invoice.try(:invoice_date)) if selected_columns.include?(INVOICE_DATE)

                if to.is_a?(TripOrder)
                  record_obj[TRUCK_TYPE]          = to.manifest.try(:truck_category).try(:name)
                  record_obj[VEHICLE_NUMBER]      = to.manifest.try(:vehicle_number)
                else
                  record_obj[TRUCK_TYPE]          = to.try(:attached_vehicle_id).present? ? to.try(:attached_vehicle).try(:vehicle).try(:truck_category).try(:name) : to.try(:truck_category).try(:name)
                  _vehicle_num                    = to.is_a?(AttachedVehicleOrder) ? to.try(:attached_vehicle).try(:vehicle).try(:registration_number)
                                                                                   : to.is_a?(VehicleOrder) ? to.vehicle_number
                                                                                                            : to.try(:vehicle).try(:registration_number)

                  record_obj[VEHICLE_NUMBER]      = _vehicle_num
                end
              end
            end

            record_obj[SPOT_VEHICLE]            = y_or_n(to.market_vehicle?) if selected_columns.include?(SPOT_VEHICLE)
            if selected_columns.include?(INDENT_REFERENCE_NUMBER)
              record_obj[INDENT_REFERENCE_NUMBER] = to.indent_reference_number if to.is_a?(TripOrder)
              record_obj[INDENT_REFERENCE_NUMBER] = to.indent_reference_number if to.is_a?(Lr) && to.try(:quote).present?
            end
            add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
          end
          sort_report(@record_array) unless @record_array.empty?
          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = @record_array.map{|rr| rr[totalable_column].is_a?(String) ? rr[totalable_column].gsub(',','').to_f : 
                                                                                              rr[totalable_column].to_f}.sum.to_f.round(2) if total_record_obj.respond_to?("#{totalable_column}=") }
          
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = number_to_currency(total_record_obj[totalable_column]) if totalable_column.present? }
            add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
          end
        end

        def sort_type(attribute)
          :string
        end
      end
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
    #memory_usage = 'RAM USAGE: ' + `pmap #{Process.pid} | tail -1`[10,40].strip
    yield if block_given?
    @my_logger.info "########### #{str}"
  end
end
