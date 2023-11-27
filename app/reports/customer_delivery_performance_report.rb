require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class CustomerDeliveryPerformanceReport
  attr_accessor *CustomerDeliveryPerformanceReportForm::ATTRIBUTES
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

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
    @value_reason_for_delay_code_id = CategoryCode.fetch_external_delivery_delay_reason(@company.id).map(&:id)

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
    @my_logger.info "REPORT Preparation complete"
    
  end

  def prepare_report

    @transport_orders = {}
    conditions = "service_provider_id = ? and type in (?) and state = ?"
    values = [@company.id, [Challan.to_s, Lr.to_s], TransportOrder::DELIVERED]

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

    if @shipper_id.present?
      conditions << " AND shipper_id = ?"
      values << @shipper_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values
    if @group_by_destination_state == 'state'
      @transport_orders = TransportOrder.where(*cond_array).order('consignee_state ASC').group(["DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta)", "reason_for_delay_code_id", "consignee_state"]).count
    elsif @group_by_destination_state == 'origin_facility'
      @transport_orders = TransportOrder.where(*cond_array).group(["DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta)", "reason_for_delay_code_id", "serving_facility_at_origin_id"]).count
    else
      @transport_orders = TransportOrder.where(*cond_array).group(["DATEDIFF(ifnull(vehicle_arrived_at_destination_at, delivered_at), original_eta)", "reason_for_delay_code_id", "shipper_id"]).count
    end
  end


  def row_name_list
    names = []
    @transport_orders.each do |data, count|
      if @group_by_destination_state == 'state'
        names.push [data[2]]
      elsif @group_by_destination_state == 'origin_facility'
          names.push [origin_facility_list(data[2]), data[2]]
      else
        names.push [shipper(data[2]), data[2]]
      end
    end
    names.uniq
  end

  def lists
    if @lists.blank?
      Hash[row_name_list.map {|name| [name.first, count_list(name.last)]} ]
    end
  end

  def count_list(name)
    counts = [0,0,0,0,0,0,0]

    @transport_orders.each do |data, count|
      if data[2] == name
        if @value_reason_for_delay_code_id.include? data[1]
          counts[5] += count
        elsif data[0].nil?
          counts[1] += count
        else
          counts[0] += data[0] < 0 ? count : 0
          counts[1] += data[0] == 0 ? count : 0
          counts[2] += data[0] == 1 ? count : 0
          counts[3] += data[0] == 2 ? count : 0
          counts[4] += data[0] > 2 ? count : 0
        end
      end
    end
    counts[6] += counts.sum
    counts = [0,0,0,0,0,0,0] if counts[6] == 0
    counts
  end


  def percentage_with_name_display
    counts = []
    lists.each do |name, count|
      data = ['','','','','','', '', 0]
      data[0] += name.to_s
      data[1] += "#{count[0]}(#{percentage(count[0],count[6]).round(2)}%)"
      data[2] += "#{count[1]}(#{percentage(count[1],count[6]).round(2)}%)"
      data[3] += "#{count[2]}(#{percentage(count[2],count[6]).round(2)}%)"
      data[4] += "#{count[3]}(#{percentage(count[3],count[6]).round(2)}%)"
      data[5] += "#{count[4]}(#{percentage(count[4],count[6]).round(2)}%)"
      data[6] += "#{count[5]}(#{percentage(count[5],count[6]).round(2)}%)"
      data[7] += count[6]
      counts.push data
    end
    counts
  end

  def percentage(num, den)
    if num.to_f > 0 && den.to_f > 0
      (num/den.to_f)*100.00
    else
      0
    end
  end

  def graph_data
    lists.to_a.map{ |l| l.flatten}.each do |l|
      l.pop
    end.unshift(['Name', 'Early Delivery', 'On Time', 'One Day Late', 'Two Days Late', 'More Than Two Days Late', 'External Factors Delay'])
  end


  def shipper(id)
    Company.where(id: id).first.try(:name)
  end

  def origin_facility_list(id)
    Facility.where(id: id).first.try(:name)
  end

  def generate_report # for html view
    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    @selected_columns.select! { |x| x.strip.length > 0 }
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    return @record_array
  end

end
