require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class FreightInvoiceMonitoringReportLrList
  attr_accessor *FreightInvoiceMonitoringReportForm::ATTRIBUTES + ['limit']
  attr_reader   :record_array, :criteria, :ordered_keys, :selected_columns, :record_lr_array

  NUMBER                    = 'number'
  LR_NUMBER                 = 'lr_number'
  TRIP_NUMBER               = 'trip_number'
  SHIPPER                   = 'shipper'
  CONSIGNOR_NAME            = 'consignor_name'
  CONSIGNOR_COMPANY_NAME    = 'consignor_company_name'
  CONSIGNOR_ADDRESS         = 'consignor_address'
  CONSIGNOR_PHONE           = 'consignor_phone'
  CONSIGNOR_CITY            = 'consignor_city'
  CONSIGNEE_NAME            = 'consignee_name'
  CONSIGNEE_COMPANY_NAME    = 'consignee_company_name'
  CONSIGNEE_ADDRESS         = 'consignee_address'
  CONSIGNEE_PHONE           = 'consignee_phone'
  CONSIGNEE_CITY            = 'consignee_city'
  PROVIDED_SERVICE_OPTION   = 'service_option'
  TRUCK_TYPE                = 'vehicle_type'
  VEHICLE_NUMBER            = 'vehicle_number'
  BILLABLE_WEIGHT           = 'billable_weight'
  FREIGHT_CHARGE            = 'base_freight_charge'
  ODA_CHARGE                = 'oda_charge'
  OTHER_CHARGE              = 'other_charge'
  TOTAL_CHARGES             = 'total_charges'
  INVOICE_NUMBER            = 'freight_invoice_number'
  DISPATCH_DATE             = 'dispatch_date'
  INVOICE_STATUS            = 'invoice_status'
  RATING_STATUS             = 'rating_status'
  SPOT_VEHICLE              = 'spot_vehicle'


  REPORT_ATTRIBUTES   = [LR_NUMBER, TRIP_NUMBER, SHIPPER, DISPATCH_DATE, CONSIGNOR_NAME, CONSIGNOR_COMPANY_NAME, CONSIGNOR_ADDRESS, CONSIGNOR_PHONE, CONSIGNOR_CITY, CONSIGNEE_NAME, CONSIGNEE_COMPANY_NAME,
                        CONSIGNEE_ADDRESS, CONSIGNEE_PHONE, CONSIGNEE_CITY, PROVIDED_SERVICE_OPTION, VEHICLE_NUMBER, TRUCK_TYPE, BILLABLE_WEIGHT, FREIGHT_CHARGE, ODA_CHARGE, OTHER_CHARGE,
                        TOTAL_CHARGES, INVOICE_NUMBER, SPOT_VEHICLE]

  VIEW_ATTRIBUTES     = [NUMBER, CONSIGNOR_COMPANY_NAME, CONSIGNEE_COMPANY_NAME, SHIPPER, PROVIDED_SERVICE_OPTION, VEHICLE_NUMBER, TRUCK_TYPE, BILLABLE_WEIGHT, TOTAL_CHARGES, INVOICE_NUMBER, SPOT_VEHICLE]

  STATUS_ATTRIBUTES   = [INVOICE_STATUS, RATING_STATUS]


  def initialize(attributes, user)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"

    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @selected_columns = @report_format == HTML_FORMAT ? VIEW_ATTRIBUTES : @index.blank? ? (REPORT_ATTRIBUTES + STATUS_ATTRIBUTES) : REPORT_ATTRIBUTES
    @ordered_keys = @report_format == HTML_FORMAT ? VIEW_ATTRIBUTES : @index.blank? ? (REPORT_ATTRIBUTES + STATUS_ATTRIBUTES) : REPORT_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############

    @company = user.employed_by
    @list_of_attributes = attributes
    @index = @index.to_i if @index.present?
    @date_range_type = 'date_range'
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @limit = 100 if @report_format == HTML_FORMAT
    @filtered_company_id = Company.find_by_name(@selected_company).try(:id)
    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
  end

  def prepare_report
    conditions = "state != ? AND not exists (select '1' from transport_order_extensions where compute_charges = false and transport_order_extensions.transport_order_id = transport_orders.id)"
    conditions << " AND not exists (select '1' from invoices where status in (?) and invoices.id = transport_orders.invoice_id)"
    values = [TransportOrder::CANCELED, [Invoice::SUBMITTED, Invoice::CLOSED]]

    if @date_type == FreightInvoiceMonitoringReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == FreightInvoiceMonitoringReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    if @report_type == FreightInvoiceMonitoringReportForm::SELL_SIDE
      conditions << " AND service_provider_id = ?"
      values << @company.id
      if @filtered_company_id.present?
        conditions << " AND shipper_id = ?"
        values << @filtered_company_id
      end
    elsif @report_type == FreightInvoiceMonitoringReportForm::BUY_SIDE
      if @filtered_company_id.present?
        conditions << " AND service_provider_id = ?"
        values << @filtered_company_id
      end
      conditions << " AND shipper_id = ?"
      values << @company.id
    end

    if @index == 0
      conditions <<" AND invoice_id is null AND (total_charge != 0.0 and total_charge is not null)"
    elsif @index == 2
      conditions <<" AND invoice_id is null AND (total_charge = 0.0 or total_charge is null)"
    elsif @index == 3
      conditions <<" AND invoice_id is not null AND (total_charge != 0.0 and total_charge is not null)"
    elsif @index == 5
      conditions <<" AND invoice_id is not null AND (total_charge = 0.0 or total_charge is null)"
    end

    @cond_array = [] << conditions
    @cond_array = @cond_array + values
    tos = TransportOrder.where(*@cond_array).order('id ASC').preload({:procurement_request => [:lrs , :transport_orders]}, :provided_service, :provided_service_option,
                          {:secondary_transport_orders => [:provided_service, :provided_service_option]}, {:booked_procurement_response => :service_provider }, :consignor_company, :consignee_company,
                           :consignor_address, :consignee_address, :truck_category)
    @count = tos.count
    tos = tos.limit(@limit).all

    @record_array = []
    @currency_code = @company.shipx_customer.currency_code  
    tos.each do |to|

    record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      if @report_format == HTML_FORMAT
        record_obj[NUMBER]                  = to
        record_obj[CONSIGNOR_COMPANY_NAME]  = to.try(:consignor_company_name)
        record_obj[CONSIGNEE_COMPANY_NAME]  = to.try(:consignee_company_name)
        record_obj[SHIPPER]                 = to.try(:shipper).try(:name)
        record_obj[PROVIDED_SERVICE_OPTION] = to.provided_service_option.try(:name)
        record_obj[VEHICLE_NUMBER]          = to.vehicle_number
        record_obj[TRUCK_TYPE]              = to.truck_category_name
        record_obj[SPOT_VEHICLE]            = y_or_n(to.market_vehicle?)
        record_obj[BILLABLE_WEIGHT]         = "#{to.chargable_weight} #{to.weight_measure}"
        record_obj[TOTAL_CHARGES]           = to.total_charge.to_f
        record_obj[INVOICE_NUMBER]          = to.invoice if to.invoice.present?

      elsif to.is_a?(TripOrder)
        @record_lr_array = []

        record_obj[LR_NUMBER]               = ''
        record_obj[TRIP_NUMBER]             = to.try(:manifest).try(:number)
        record_obj[PROVIDED_SERVICE_OPTION] = to.provided_service_option.try(:name)
        record_obj[TRUCK_TYPE]              = to.truck_category.try(:name)
        record_obj[VEHICLE_NUMBER]          = to.try(:manifest).try(:vehicle_number)
        record_obj[SPOT_VEHICLE]            = y_or_n(to.market_vehicle?)
        record_obj[BILLABLE_WEIGHT]         = ''
        record_obj[FREIGHT_CHARGE]          = to.freight_charge.to_f
        record_obj[ODA_CHARGE]              = to.charge_for(TransportOrder::ODA_CHARGE[:description]).to_f
        record_obj[TOTAL_CHARGES]           = to.total_charge.to_f
        record_obj[OTHER_CHARGE]            = find_other_charge_by(record_obj[TOTAL_CHARGES], [record_obj[FREIGHT_CHARGE], record_obj[ODA_CHARGE]])
        record_obj[INVOICE_NUMBER]          = to.invoice_id
        record_obj[DISPATCH_DATE]           = get_datetime(to.dispatch_date)
        record_obj[CONSIGNOR_NAME]          = to.try(:consignor_name)
        record_obj[CONSIGNOR_COMPANY_NAME]  = to.try(:consignor_company_name)
        record_obj[CONSIGNOR_ADDRESS]       = to.try(:consignor_address_text)
        record_obj[CONSIGNOR_CITY]          = to.consignor_city.present? ? to.consignor_city : to.try(:consignor_address).try(:city)
        record_obj[CONSIGNOR_PHONE]         = to.consignor_phone.present? ? "\"#{to.consignor_phone}\"" : "\"#{to.try(:consignor_address).try(:phone_number)}\""
        record_obj[CONSIGNEE_NAME]          = to.try(:consignee_name)
        record_obj[CONSIGNEE_COMPANY_NAME]  = to.try(:consignee_company_name)
        record_obj[CONSIGNEE_ADDRESS]       = to.try(:consignee_address_text)
        record_obj[CONSIGNEE_CITY]          = to.consignee_city.present? ? to.consignee_city : to.try(:consignee_address).try(:city)
        record_obj[CONSIGNEE_PHONE]         = to.consignee_phone.present? ? "\"#{to.consignee_phone}\"" : "\"#{to.try(:consignee_address).try(:phone_number)}\""
        record_obj[SHIPPER]                 = to.try(:shipper).try(:name)
        if @index.blank?
          record_obj[INVOICE_STATUS]        = record_obj[INVOICE_NUMBER].present? ? 'Trips eligible for invoice' : 'Trips not yet eligible for invoicing'
          record_obj[RATING_STATUS]         = record_obj[TOTAL_CHARGES].present? && !record_obj[TOTAL_CHARGES].to_f.zero? ? 'Trips is rated' : 'Trips is not rated'
        end
        # add_report_obj_for_selected_col_to_record_array(@record_lr_array, record_obj, @sel_record_class, @selected_columns)
        
        # to.lrs.each do |lr|
        #   record_obj[LR_NUMBER]               = lr.number
        #   record_obj[TRIP_NUMBER]             = to.try(:manifest).try(:number)
        #   record_obj[PROVIDED_SERVICE_OPTION] = ''
        #   record_obj[TRUCK_TYPE]              = ''
        #   record_obj[VEHICLE_NUMBER]          = ''
        #   record_obj[BILLABLE_WEIGHT]         = "#{lr.chargable_weight} #{lr.weight_measure}"
        #   record_obj[FREIGHT_CHARGE]          = ''
        #   record_obj[ODA_CHARGE]              = ''
        #   record_obj[TOTAL_CHARGES]           = ''
        #   record_obj[OTHER_CHARGE]            = ''
        #   record_obj[INVOICE_NUMBER]          = ''
        #   record_obj[DISPATCH_DATE]           = ''
        #   record_obj[CONSIGNOR_NAME]          = lr.consignor_name
        #   record_obj[CONSIGNOR_COMPANY_NAME]  = lr.consignor_company_name
        #   record_obj[CONSIGNOR_ADDRESS]       = lr.consignor_address_text
        #   record_obj[CONSIGNOR_CITY]          = lr.consignor_city.present? ? lr.consignor_city : lr.consignor_address.try(:city)
        #   record_obj[CONSIGNOR_PHONE]         = lr.consignor_phone.present? ? "\"#{lr.consignor_phone}\"" : "\"#{lr.consignor_address.try(:phone_number)}\""
        #   record_obj[CONSIGNEE_NAME]          = lr.consignee_name
        #   record_obj[CONSIGNEE_COMPANY_NAME]  = lr.consignee_company_name
        #   record_obj[CONSIGNEE_ADDRESS]       = lr.consignee_address_text
        #   record_obj[CONSIGNEE_CITY]          = lr.consignee_city.present? ? lr.consignee_city : lr.consignee_address.try(:city)
        #   record_obj[CONSIGNEE_PHONE]         = lr.consignee_phone.present? ? "\"#{lr.consignee_phone}\"" : "\"#{lr.consignee_address.try(:phone_number)}\""
        #   record_obj[SHIPPER]                 = lr.try(:shipper).try(:name)
        #   if @index.blank?
        #     record_obj[INVOICE_STATUS]        = 'LRs not yet eligible for invoicing'
        #     record_obj[RATING_STATUS]         = 'LRs is not rated'
        #   end

        #   add_report_obj_for_selected_col_to_record_array(@record_lr_array, record_obj, @sel_record_class, @selected_columns)
        # end
        # @record_lr_array.pop
        # @record_array.push *@record_lr_array

      else
        record_obj[LR_NUMBER]               = to.is_a?(AttachedVehicleOrder) ? to.display_name : to.number
        record_obj[TRIP_NUMBER]             = ''
        record_obj[PROVIDED_SERVICE_OPTION] = to.provided_service_option.try(:name)
        record_obj[TRUCK_TYPE]              = to.truck_category_name
        record_obj[VEHICLE_NUMBER]          = to.vehicle_number
        record_obj[SPOT_VEHICLE]            = y_or_n(to.market_vehicle?)
        record_obj[BILLABLE_WEIGHT]         = "#{to.chargable_weight} #{to.weight_measure}"
        record_obj[FREIGHT_CHARGE]          = to.freight_charge.to_f
        record_obj[ODA_CHARGE]              = to.charge_for(TransportOrder::ODA_CHARGE[:description]).to_f
        record_obj[TOTAL_CHARGES]           = to.total_charge.to_f
        record_obj[OTHER_CHARGE]            = to.total_charge.to_f - (to.charge_for(TransportOrder::ODA_CHARGE[:description]).to_f + to.freight_charge.to_f)
        record_obj[INVOICE_NUMBER]          = to.invoice_id
        record_obj[DISPATCH_DATE]           = get_datetime(to.dispatch_date)
        record_obj[CONSIGNOR_NAME]          = to.try(:consignor_name)
        record_obj[CONSIGNOR_COMPANY_NAME]  = to.try(:consignor_company_name)
        record_obj[CONSIGNOR_ADDRESS]       = to.try(:consignor_address_text)
        record_obj[CONSIGNOR_CITY]          = to.consignor_city.present? ? to.consignor_city : to.try(:consignor_address).try(:city)
        record_obj[CONSIGNOR_PHONE]         = to.consignor_phone.present? ? "\"#{to.consignor_phone}\"" : "\"#{to.try(:consignor_address).try(:phone_number)}\""
        record_obj[CONSIGNEE_NAME]          = to.try(:consignee_name)
        record_obj[CONSIGNEE_COMPANY_NAME]  = to.try(:consignee_company_name)
        record_obj[CONSIGNEE_ADDRESS]       = to.try(:consignee_address_text)
        record_obj[CONSIGNEE_CITY]          = to.consignee_city.present? ? to.consignee_city : to.try(:consignee_address).try(:city)
        record_obj[CONSIGNEE_PHONE]         = to.consignee_phone.present? ? "\"#{to.consignee_phone}\"" : "\"#{to.try(:consignee_address).try(:phone_number)}\""
        record_obj[SHIPPER]                 = to.try(:shipper).try(:name)
        if @index.blank?
          record_obj[INVOICE_STATUS]        = record_obj[INVOICE_NUMBER].present? ? 'Lrs eligible for invoice' : 'Lrs not yet eligible for invoicing'
          record_obj[RATING_STATUS]         = record_obj[TOTAL_CHARGES].present? && !record_obj[TOTAL_CHARGES].to_f.zero? ? 'Lrs is rated' : 'Lrs is not rated'
        end
      end
      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end
  end

  def list_of_attributes
    return @list_of_attributes
  end

  def total_count
    @count
  end

  def generate_header
    @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
  end

  def criterias_header
    criterias =['','','','']
    if @date_type.present?
      criterias.push 'DATE RANGE ='
      criterias.push "FROM #{get_date_for_criteria(@start_date)} TO #{get_date_for_criteria(@end_date)} ( #{@date_type.titleize} )"
      criterias.push ''
    end

    if @report_type.present?
      criterias.push 'TYPE ='
      criterias.push @report_type.titleize
      criterias.push ''
      
      if @selected_company.present?
        @report_type == FreightInvoiceMonitoringReportForm::SELL_SIDE ? (criterias.push 'CUSTOMER =') : (criterias.push 'VENDOR =')
        criterias.push @selected_company.titleize
        criterias.push ''
      end
    end

    if @index.present?
      criterias.push 'INVOICE STATUS ='
      if @index == 0 || @index == 1 || @index == 2
        criterias.push 'LRs not yet eligible for invoicing'
      else
        criterias.push 'LRs eligible for invoice'
      end
      criterias.push ''

      criterias.push 'RATING STATUS ='
      if @index == 0 || @index == 3
        criterias.push 'LRs/Trips is rated'
      else
        criterias.push 'LRs/Trips is not rated'
      end
      criterias.push ''
    end
    criterias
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

end
