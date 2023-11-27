require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ZeroFreightChargeReport
  attr_accessor *ZeroFreightChargeReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  CONSIGNMENT_NUMBER      = 'consignment_no'
  CONSIGNOR_COMPANY_NAME  = 'consignor_company_name'
  CONSIGNOR_CITY          = 'consignor_city'
  CONSIGNOR_STATE         = 'consignor_state'
  CONSIGNEE_COMPANY_NAME  = 'consignee_company_name'
  CONSIGNEE_CITY          = 'consignee_city'
  CONSIGNEE_STATE         = 'consignee_state'
  STATUS                  = 'status'
  SERVICE_OPTION          = 'service'
  TOTAL_WEIGHT            = 'total_weight'
  WEIGHT_UOM              = 'weight_uom'
  CONSIGNMENT_VALUE       = 'consignment_value'
  CUSTOMER_NAME           = 'customer_name'
  VENDOR_NAME             = 'vendor_name'
  COMPUTE_CHARGES         = 'compute_charges'


  SELECTED_ATTRIBUTES =[CONSIGNMENT_NUMBER, CONSIGNOR_COMPANY_NAME, CONSIGNOR_CITY, CONSIGNOR_STATE, CONSIGNEE_COMPANY_NAME, CONSIGNEE_CITY, CONSIGNEE_STATE, STATUS, SERVICE_OPTION, 
                        TOTAL_WEIGHT, WEIGHT_UOM, CONSIGNMENT_VALUE, CUSTOMER_NAME, VENDOR_NAME, COMPUTE_CHARGES]


  def initialize(attributes, user)
    @my_logger  = Rails.logger
    log_time "============================================"
    log_time "########## attributes: #{attributes.sort.inspect}"
    
    log_time "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @current_company = user.employed_by
    log_time "initializtion done, prepare report now"
    prepare_report
    log_time "REPORT Preparation complete"
  end

  def prepare_report

    @record_array = []

    conditions = " type != ? AND state != ? AND attached_vehicle_order_id is null AND not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id )"
    conditions <<" AND (total_charge is null or total_charge = 0.0) AND ifnull(dispatch_date, created_at) BETWEEN ? AND ?"
    values = [TripOrder.to_s, Lr::CANCELED, @start_date.midnight, @end_date_plus_one.midnight]

    #conditions <<" AND not exists (select '1' from charge_line_items where description = 'freight_charge' AND chargeable_id != transport_orders.id)"

    if @customer_id.present?
      conditions << " AND shipper_id = ?"
      values << @customer_id

      if @customer_id.to_i != @current_company.id
        conditions << " AND service_provider_id = ?"
        values << @current_company.id
      end
    end

    if @vendor_id.present?
      conditions << " AND service_provider_id = ?"
      values << @vendor_id

      if @vendor_id.to_i != @current_company.id
        conditions << " AND shipper_id = ?"
        values << @current_company.id
      end
    end

    if @service_id.present?
      conditions << " AND service_id = ?"
      values << @service_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values
    transport_orders = TransportOrder.where(*cond_array).order('id ASC').preload({:secondary_transport_orders => :provided_service}, :provided_service, :service_provider, :shipper).all

    @my_logger.info "############ TransportOrder size: #{transport_orders.size}"
    @my_logger.info "############ Selected TransportOrders: #{transport_orders.map { |to| to.id}.inspect}"

    @record_array = []
    transport_orders.each do |to|
    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })


      record_obj[CONSIGNMENT_NUMBER]      = to.number
      record_obj[CONSIGNOR_COMPANY_NAME]  = to.consignor_company_name
      record_obj[CONSIGNOR_CITY]          = to.consignor_city
      record_obj[CONSIGNOR_STATE]         = to.consignor_state
      record_obj[CONSIGNEE_COMPANY_NAME]  = to.consignee_company_name
      record_obj[CONSIGNEE_CITY]          = to.consignee_city
      record_obj[CONSIGNEE_STATE]         = to.consignee_state
      record_obj[STATUS]                  = to.status
      record_obj[SERVICE_OPTION]          = to.service_name
      record_obj[CUSTOMER_NAME]           = to.shipper_name
      record_obj[VENDOR_NAME]             = to.service_provider_name
      record_obj[TOTAL_WEIGHT]            = to.weight.to_f
      record_obj[WEIGHT_UOM]              = to.weight_measure
      record_obj[CONSIGNMENT_VALUE]       = to.consignment_value.to_f
      record_obj[COMPUTE_CHARGES]         = to.automatic_charge_computation_required?.try(:to_s).try(:titleize)

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
    end
    sort_report(@record_array) unless @record_array.empty?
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
