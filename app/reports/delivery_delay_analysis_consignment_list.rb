require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class DeliveryDelayAnalysisConsignmentList
  attr_accessor *DeliveryDelayAnalysisReportForm::ATTRIBUTES + ['date_difference', 'name']
  attr_reader   :criteria


  def initialize(attributes, user)

    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.sort.inspect}"
    
    @my_logger.info "initializing"
    attributes.each do |k, v|
      send "#{k}=", v
    end
    @company = user.employed_by
    @date_range_type = "date_range"
    @date_difference = @date_difference.to_i
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @category_code_ids = CategoryCode.where("name = ?", @name).map{|cc| cc.id} if @name.present?

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
    @my_logger.info "REPORT Preparation complete"
    
  end

  def prepare_report

    @transport_orders = {}
    conditions = "service_provider_id = ?"
    values = [@company.id]

    if @name.present?
      conditions <<" AND reason_for_delay_code_id in (?)"
      values << @category_code_ids
    end

    conditions << " AND (delivered_at BETWEEN ? AND ? AND type in (?)) AND state = ?"
    values << @start_date.midnight
    values << @end_date_plus_one.midnight
    values << [Challan.to_s, Lr.to_s]
    values << TransportOrder::DELIVERED

    if @origin_facility_id.present?
      conditions << " AND (consignor_address_id = ? OR serving_facility_at_origin_id = ?)"
      values << @origin_facility_id
      values << @origin_facility_id
    end

    if @destination_facility_id.present?
      conditions << " AND (consignee_address_id = ? OR serving_facility_at_destination_id = ?)"
      values << @destination_facility_id
      values << @destination_facility_id
    end

    if @destination_state != 'Select State'
      conditions << " AND consignee_state = ?"
      values << @destination_state.to_s
    end

    if @service_id.present?
      conditions << " AND service_id = ?"
      values << @service_id
    end

    if @shipper_id.present?
      conditions << " AND shipper_id = ?"
      values << @shipper_id
    end

    if @date_difference == 2
      conditions <<" AND (DATEDIFF(delivered_at, original_eta) = 1)"
    elsif @date_difference == 3
      conditions <<" AND (DATEDIFF(delivered_at, original_eta) = 2)"
    elsif @date_difference == 4
      conditions <<" AND (DATEDIFF(delivered_at, original_eta) = 3)"
    elsif @date_difference == 5
      conditions <<" AND (DATEDIFF(delivered_at, original_eta) = 4)"
    elsif @date_difference == 6
      conditions <<" AND (DATEDIFF(delivered_at, original_eta) > 4)"
    end

    @cond_array = [] << conditions
    @cond_array = @cond_array + values

  end

  def transport_orders_list
    TransportOrder.where(*@cond_array).order('id ASC').preload({:procurement_request => [:lrs , :transport_orders]},
                         :provided_service, {:secondary_transport_orders => :provided_service}, {:booked_procurement_response => :service_provider }, 
                         :consignor_company, :consignee_company, :consignor_address, :consignee_address)
  end

  def delayed_by(delay)
    if delay == 2
      'one_day_late'
    elsif delay == 3
      'two_days_late'
    elsif delay == 4
      'three_days_late'
    elsif delay == 5
      'four_days_late'
    elsif delay == 6
      'more_than_four_days_late'
    end
  end

end
