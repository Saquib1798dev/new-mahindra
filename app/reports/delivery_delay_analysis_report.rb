require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class DeliveryDelayAnalysisReport
  attr_accessor *DeliveryDelayAnalysisReportForm::ATTRIBUTES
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
    @category_codes = CategoryCode.all.map{|cc| [cc.id, cc.name]}

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report    
    
    @my_logger.info "REPORT Preparation complete"
    
  end

  def prepare_report

    @transport_orders = {}
    conditions = "service_provider_id = ? and reason_for_delay_code_id is not null"
    values = [@company.id]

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

    cond_array = [] << conditions
    cond_array = cond_array + values

    @transport_orders = TransportOrder.where(*cond_array).group(["DATEDIFF(delivered_at, original_eta)", "reason_for_delay_code_id"]).count

  end


  def row_name_list
    names = []
    @transport_orders.each do |data, count|
      names.push reason_code(data[1])
    end
    names.uniq
  end

  def lists
    if @lists.blank?
      Hash[row_name_list.map {|name| [name, count_list(name)]} ]
    end
  end

  def count_list(name)
    external =['']
    counts = [0,0,0,0,0,0]

    @transport_orders.each do |data, count|
      if reason_code(data[1]) == name && !(data[0].nil?)
        if @value_reason_for_delay_code_id.include? data[1]
          external = ["Y"]
        else
          external = ["N"]
        end
        counts[0] += data[0] == 1 ? count : 0
        counts[1] += data[0] == 2 ? count : 0
        counts[2] += data[0] == 3 ? count : 0
        counts[3] += data[0] == 4 ? count : 0
        counts[4] += data[0] > 4 ? count : 0
      end
    end
    counts[5] += counts.sum
    counts = [0,0,0,0,0,0] if counts[5] == 0
    external + counts
  end


  def percentage_with_name_display
    counts = []
    lists.each do |name, count|
      data = ['','','','','','', '', 0]
      data[0] += name.to_s
      data[1] += count[0]
      data[2] += "#{count[1]}(#{percentage(count[1],count[6]).round(2)}%)"
      data[3] += "#{count[2]}(#{percentage(count[2],count[6]).round(2)}%)"
      data[4] += "#{count[3]}(#{percentage(count[3],count[6]).round(2)}%)"
      data[5] += "#{count[4]}(#{percentage(count[4],count[6]).round(2)}%)"
      data[6] += "#{count[5]}(#{percentage(count[5],count[6]).round(2)}%)"
      data[7] += count[6]
      counts.push data
    end
    counts.reject { |c| c.first.empty? }
  end

  def percentage(num, den)
    if num.to_f > 0 && den.to_f > 0
      (num/den.to_f)*100.00
    else
      0
    end
  end

  def graph_data
    lists.to_a.map{ |l| l.flatten}.reject { |c| c.first.empty? }.each do |l|
      l.delete_if{|i|i=="N" || i=="Y"}
      l.pop
    end.unshift(['Name', 'One Day Late', 'Two Days Late', 'Three Days Late', 'Four Days Late', 'More than 4 Days Late'])
  end


  def reason_code(id)
    name = ""
    @category_codes.each do |cc|
      if cc.first == id
        name = cc.last
      end
    end
    name
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    return @record_array
  end

end
