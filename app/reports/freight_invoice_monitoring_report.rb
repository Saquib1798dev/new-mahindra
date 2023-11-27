require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class FreightInvoiceMonitoringReport
  attr_accessor *FreightInvoiceMonitoringReportForm::ATTRIBUTES
  attr_reader   :criteria, :lists, :record_array, :ordered_keys, :selected_columns

  CUSTOMER                                      = 'customer'
  VENDOR                                        = 'vendor'
  NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_RATED     = 'number_of_lr_or_trip_uninvoiced_and_rated'
  UNINVOICED_TOTAL_CHARGES                      = 'uninvoiced_total_charges'
  NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_NOT_RATED = 'number_of_lr_or_trip_uninvoiced_and_not_rated'
  NUMBER_OF_LR_OR_TRIP_INVOICED_AND_RATED       = 'number_of_lr_or_trip_invoiced_and_rated'
  INVOICED_TOTAL_CHARGES                        = 'invoiced_total_charges'
  NUMBER_OF_LR_OR_TRIP_INVOICED_AND_NOT_RATED   = 'number_of_lr_or_trip_invoiced_and_not_rated'

  SELECTED_ATTRIBUTES =[CUSTOMER, NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_RATED, UNINVOICED_TOTAL_CHARGES, NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_NOT_RATED, NUMBER_OF_LR_OR_TRIP_INVOICED_AND_RATED,
                        INVOICED_TOTAL_CHARGES, NUMBER_OF_LR_OR_TRIP_INVOICED_AND_NOT_RATED]

  ALL_ATTRIBUTES      =[VENDOR, NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_RATED, UNINVOICED_TOTAL_CHARGES, NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_NOT_RATED, NUMBER_OF_LR_OR_TRIP_INVOICED_AND_RATED,
                        INVOICED_TOTAL_CHARGES, NUMBER_OF_LR_OR_TRIP_INVOICED_AND_NOT_RATED]

  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end

    @should_print_detailed_report = @report_type == FreightInvoiceMonitoringReportForm::BUY_SIDE
    @selected_columns = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES
    @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*@selected_columns.map(&:to_sym))
    ############


    @company = user.employed_by

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    

    @my_logger.info "REPORT Preparation complete"
    
  end

  def prepare_report
    @transport_orders = []
    @record_array = []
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

    if @report_type == FreightInvoiceMonitoringReportForm::SELL_SIDE && @shipper_id.present?
      conditions <<" AND shipper_id = ?"
      values << @shipper_id
    elsif @report_type == FreightInvoiceMonitoringReportForm::BUY_SIDE && @service_provider_id.present?
      conditions <<" AND service_provider_id = ?"
      values << @service_provider_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    if @report_type == FreightInvoiceMonitoringReportForm::SELL_SIDE
      to = TransportOrder.where(*cond_array).where("service_provider_id = ?", @company.id).order('shipper_id ASC').group(:shipper_id, 'invoice_id is null', '(total_charge = 0.0 or total_charge is null)').select('shipper_id as filtered_company_id, count(1) as count_of_to, sum(total_charge) as sum_total_charges, invoice_id is null as uninvoiced_to, (total_charge = 0.0 or total_charge is null) as not_rated_to').all
    elsif @report_type == FreightInvoiceMonitoringReportForm::BUY_SIDE
      to = TransportOrder.where(*cond_array).where("shipper_id = ?", @company.id).order('service_provider_id ASC').group(:service_provider_id, 'invoice_id is null', '(total_charge = 0.0 or total_charge is null)').select('service_provider_id as filtered_company_id, count(1) as count_of_to, sum(total_charge) as sum_total_charges, invoice_id is null as uninvoiced_to, (total_charge = 0.0 or total_charge is null) as not_rated_to').all
    end
      @transport_orders = to.map{|lr| [lr.filtered_company_id, lr.uninvoiced_to.zero?, lr.not_rated_to.zero?, lr.count_of_to, lr.sum_total_charges.to_f]}


    lists.each do |c, counts|
      record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

      if @report_type == FreightInvoiceMonitoringReportForm::SELL_SIDE
        record_obj[CUSTOMER]                    = c
      elsif @report_type == FreightInvoiceMonitoringReportForm::BUY_SIDE
        record_obj[VENDOR]                      = c
      end
      record_obj[NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_RATED]       = counts[0]
      record_obj[UNINVOICED_TOTAL_CHARGES]                        = counts[1]
      record_obj[NUMBER_OF_LR_OR_TRIP_UNINVOICED_AND_NOT_RATED]   = counts[2]
      record_obj[NUMBER_OF_LR_OR_TRIP_INVOICED_AND_RATED]         = counts[3]
      record_obj[INVOICED_TOTAL_CHARGES]                          = counts[4]
      record_obj[NUMBER_OF_LR_OR_TRIP_INVOICED_AND_NOT_RATED]     = counts[5]

      add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, @selected_columns)
    end

  end


  def row_name_list
    names = []
    if @service_provider_id.present?
      names.push [company_name(@service_provider_id), @service_provider_id.to_i]
    elsif @shipper_id.present?
      names.push [company_name(@shipper_id), @shipper_id.to_i]
    else
      @transport_orders.each do |data|
        names.push [company_name(data[0]), data[0].to_i]
      end
    end
    names.uniq
  end

  def lists
    if @lists.blank?
      Hash[row_name_list.map {|name| [name.first, count_list(name.last)]} ]
    end
  end

  def count_list(id)
    counts = [0,'',0,0,'',0]
    invoiced_charges = 0
    uninvoiced_charges = 0

    @transport_orders.each do |data|
      if data[0] == id
        if data[1] == false
          if data[2] == true
            counts[0] += data[3]
          else
            counts[2] += data[3]
          end
          invoiced_charges += data[4]
        else
          if data[2] == true
            counts[3] += data[3]
          else
            counts[5] += data[3]
          end
          uninvoiced_charges += data[4]
        end
      end
    end
    currency_code = @company.shipx_customer.try(:currency_code) || @company.try(:currency_code)
    counts[1] += "#{currency_code}#{invoiced_charges}"
    counts[4] += "#{currency_code}#{uninvoiced_charges}"
    counts
  end

  def company_name(id)
    Company.where(id: id).first.try(:name)
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    return @record_array
  end

  def generate_header
    @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
  end

end
