require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class DeliveryPerformanceConsignmentList

  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DELIVERY_DATE           = 'delivery_date'
  DISPATCH_DATE           = 'dispatch_date'
  DATE_TYPE_OPTIONS       = [READY_FOR_PICKUP_DATE, DELIVERY_DATE, DISPATCH_DATE]

  attr_accessor *CustomerDeliveryPerformanceReportForm::ATTRIBUTES + ['date_difference', 'name', 'shipper'],
                *ServiceProviderDeliveryPerformanceReportForm::ATTRIBUTES + ['date_difference', 'name', 'shipper']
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
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @date_difference = @date_difference.to_i
    @name = ["yes", "state"].include?(@group_by_destination_state) ? @name : @group_by_destination_state == "origin_facility" ? @company.facilities.find_by_name(@name) : Company.find_by_name(@name).id
    @value_reason_for_delay_code_id = CategoryCode.fetch_external_delivery_delay_reason(@company.id).map(&:id)

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report

    @my_logger.info "REPORT Preparation complete"

  end

  def prepare_report

    conditions = @shipper == 'true' ? "service_provider_id = ? and type in (?) and state = ?" : "shipper_id = ? and type in (?) and state = ?"
    values = [@company.id, [Challan.to_s, Lr.to_s], TransportOrder::DELIVERED]

    if ["yes", 'state'].include?(@group_by_destination_state)
      conditions << " AND (consignee_state = ? OR consignee_state is null)"
      values << @name
    elsif @group_by_destination_state == 'origin_facility'
      conditions << " AND (consignor_address_id = ? OR serving_facility_at_origin_id = ?)"
      values << @name
      values << @name
    elsif @shipper == 'true'
      conditions << " AND shipper_id = ?"
      values << @name
    else
      conditions << " AND service_provider_id = ?"
      values << @name
    end

    if @date_type == DeliveryPerformanceConsignmentList::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryPerformanceConsignmentList::READY_FOR_PICKUP_DATE
      conditions << " AND ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryPerformanceConsignmentList::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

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

    if @service_id.present?
      conditions << " AND service_id = ?"
      values << @service_id
    end

    if @date_difference == 6
      conditions <<" AND reason_for_delay_code_id in (?)"
      values << @value_reason_for_delay_code_id
    elsif @date_difference == 1
      conditions <<" AND (DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) < 0)"
    elsif @date_difference == 2
      conditions <<" AND ((DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) = 0) OR (DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) is null))"
    elsif @date_difference == 3
      conditions <<" AND (DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) = 1)"
    elsif @date_difference == 4
      conditions <<" AND (DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) = 2)"
    elsif @date_difference == 5
      conditions <<" AND (DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta) > 2)"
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
    if delay == 6
      'external_factors_delay'
    elsif delay == 1
      'early_delivery'
    elsif delay == 2
      'on_time'
    elsif delay == 3
      'one_day_late'
    elsif delay == 4
      'two_days_late'
    elsif delay == 5
      'more_than_two_days_late'
    end
  end

end
