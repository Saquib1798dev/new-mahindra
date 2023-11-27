require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ShipmentSummaryReport
  attr_accessor *ShipmentSummaryReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :criteria, :selected_columns


  REQUEST_NUMBER            = 'request_no'
  CONSIGNMENT_NUMBER        = 'consignment_no'
  BRANCH                    = 'branch'
  NO_OF_CONSIGNMENTS        = 'no_of_consignments'
  NO_OF_ITEMS               = 'no_of_items'
  CONSIGNOR                 = 'consignor'
  CONSIGNEE                 = 'consignee'
  TOTAL_WEIGHT              = 'total_weight'
  DATE                      = 'date'
  DISPATCH_DATE             = 'dispatch_date'
  CREATION_DATE             = 'creation_date'
  READY_FOR_PICKUP_DATE     = 'ready_for_pickup_date'
  CONSIGNMENT_STATUS        = 'status'
  POD_COPY_RECEIVED         = 'pod_received'
  SERVICE                   = 'service'
  VOLUMENTRIC_WEIGHTS       = 'volumentric_weights'

  DETAILED_ATTRIBUTES                                           = [REQUEST_NUMBER, READY_FOR_PICKUP_DATE, CONSIGNMENT_NUMBER, CONSIGNOR, CONSIGNEE, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS,
                                                                   NO_OF_ITEMS, DATE, DISPATCH_DATE, CONSIGNMENT_STATUS, POD_COPY_RECEIVED, SERVICE]
  SUMMARY_BY_BRANCH_ATTRIBUTES                                  = [BRANCH, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]
  SUMMARY_BY_BRANCH_ATTRIBUTES_AND_SERVICE                      = [BRANCH, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]
  SUMMARY_BY_BRANCH_AND_DISPATCH_DATE_ATTRIBUTES                = [BRANCH, DISPATCH_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]
  SUMMARY_BY_BRANCH_AND_CREATION_DATE_ATTRIBUTES                = [BRANCH, CREATION_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]  
  SUMMARY_BY_BRANCH_AND_DISPATCH_DATE_ATTRIBUTES_AND_SERVICE    = [BRANCH, DISPATCH_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]
  SUMMARY_BY_BRANCH_AND_CREATION_DATE_ATTRIBUTES_AND_SERVICE    = [BRANCH, CREATION_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]
  SUMMARY_BY_CONSIGNOR_ATTRIBUTES                               = [CONSIGNOR, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]
  SUMMARY_BY_CONSIGNOR_ATTRIBUTES_AND_SERVICE                   = [CONSIGNOR, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]
  SUMMARY_BY_CONSIGNOR_AND_DISPATCH_DATE_ATTRIBUTES             = [CONSIGNOR, DISPATCH_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]
  SUMMARY_BY_CONSIGNOR_AND_CREATION_DATE_ATTRIBUTES             = [CONSIGNOR, CREATION_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS]
  SUMMARY_BY_CONSIGNOR_AND_DISPATCH_DATE_ATTRIBUTES_AND_SERVICE = [CONSIGNOR, DISPATCH_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]
  SUMMARY_BY_CONSIGNOR_AND_CREATION_DATE_ATTRIBUTES_AND_SERVICE = [CONSIGNOR, CREATION_DATE, CONSIGNMENT_STATUS, NO_OF_CONSIGNMENTS, NO_OF_ITEMS, TOTAL_WEIGHT, VOLUMENTRIC_WEIGHTS, SERVICE]

  DATE_ATTRIBUTES=[DATE, READY_FOR_PICKUP_DATE, DISPATCH_DATE]
  TIME_ATTRIBUTES=[]
  NUMERIC_ATTRIBUTES=[NO_OF_ITEMS]

  def initialize(attributes, user_location=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end
    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }

    @is_summary = @summary_or_detail == ShipmentSummaryReportForm::SUMMARY ? true : false
    @is_detail = @is_summary == true ? false : true
    @summary_by_date = @summary_by_date == 'true' ? true : false
    @summary_by_service = @summary_by_service == 'true' ? true : false
    @add_pending_pods = @add_pending_pods == '1' ? true : false
    if @is_summary == true
      if @summary_by_branch_or_consignor == ShipmentSummaryReportForm::BY_BRANCH
        if @summary_by_date == true && @summary_by_service == true
          if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
            @ordered_keys = SUMMARY_BY_BRANCH_AND_DISPATCH_DATE_ATTRIBUTES_AND_SERVICE
            @criteria = "Summary by Branch, Service and Dispatch Date"
          else
            @ordered_keys = SUMMARY_BY_BRANCH_AND_CREATION_DATE_ATTRIBUTES_AND_SERVICE
            @criteria = "Summary by Branch, Service and Creation Date"
          end
          @is_summary_by_branch_and_date_and_service = true
        elsif @summary_by_date == true
          if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
            @ordered_keys = SUMMARY_BY_BRANCH_AND_DISPATCH_DATE_ATTRIBUTES
            @criteria = "Summary by Branch and Dispatch Date"
          else
            @ordered_keys = SUMMARY_BY_BRANCH_AND_CREATION_DATE_ATTRIBUTES
            @criteria = "Summary by Branch and Creation Date"
          end
          @is_summary_by_branch_and_date = true
        elsif @summary_by_service == true
          @ordered_keys = SUMMARY_BY_BRANCH_ATTRIBUTES_AND_SERVICE
          @criteria = "Summary by Branch and Service"
          @is_summary_by_branch_and_service = true
        else
          @ordered_keys = SUMMARY_BY_BRANCH_ATTRIBUTES
          @criteria = "Summary by Branch"
          @is_summary_by_branch = true
        end
      elsif @summary_by_branch_or_consignor == ShipmentSummaryReportForm::BY_CONSIGNOR
        if @summary_by_date == true &&  @summary_by_service == true
          if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
            @ordered_keys = SUMMARY_BY_CONSIGNOR_AND_DISPATCH_DATE_ATTRIBUTES_AND_SERVICE
            @criteria = "Summary by Consignor, Service and Dispatch Date"
          else
            @ordered_keys = SUMMARY_BY_CONSIGNOR_AND_CREATION_DATE_ATTRIBUTES_AND_SERVICE
            @criteria = "Summary by Consignor, Service and Creation Date"
          end
          @is_summary_by_consignor_and_date_and_service = true
        elsif @summary_by_date == true
          if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
            @ordered_keys = SUMMARY_BY_CONSIGNOR_AND_DISPATCH_DATE_ATTRIBUTES
            @criteria = "Summary by Consignor and Dispatch Date"
          else
            @ordered_keys = SUMMARY_BY_CONSIGNOR_AND_CREATION_DATE_ATTRIBUTES
            @criteria = "Summary by Consignor and Creation Date"
          end
          @is_summary_by_consignor_and_date = true
        elsif @summary_by_service == true
          @ordered_keys = SUMMARY_BY_CONSIGNOR_ATTRIBUTES_AND_SERVICE
          @criteria = "Summary by Consignor and Service"
          @is_summary_by_consignor_and_service = true
        else
          @ordered_keys = SUMMARY_BY_CONSIGNOR_ATTRIBUTES
          @criteria = "Summary by Consignor"
          @is_summary_by_consignor = true
        end
      end
    else
      if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
        @ordered_keys = DETAILED_ATTRIBUTES
      else
        @ordered_keys = DETAILED_ATTRIBUTES - [DISPATCH_DATE]
      end
      @criteria = "Detail Report"
    end
    if @add_pending_pods == true
      @criteria = @criteria + " (with consignments pending pods)"
    end

    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    @current_user = User.find(@current_user_id)
    @current_company = Company.find(@current_company_id)
    if @current_user.facility.is_primary
      @facility_ids = @facility_id.present? ? [@facility_id] : @current_company.facility_ids
    else
      @facility_ids = @facility_id.present? ? [@facility_id] : @current_user.facility_ids
    end


    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    prepare_report
  end

  def prepare_report
    consignments, delivered_consignments = [], []

    states = Lr::SHIPMENT_SUMMARY_REPORT_STATUSES
    if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
      states = states - [Lr::CREATED, Lr::PICKUP_RECORDED]
    elsif @consignment_status == ShipmentSummaryReportForm::CREATED
      states = states - [Lr::DISPATCHED]
    end
    states_str = states.map { |state| "'#{state}'" }.join(', ')
    if @consignor_address_id.present?
      query =  Lr.where(:service_provider_id => @current_company_id,  :serving_facility_at_origin_id => @facility_ids, :consignor_address_id => @consignor_address_id).
                         where("state in (#{states_str})").
                         where("ready_for_pickup_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight).
                         order('id ASC').
                         includes([{:quote => :events}, {:manifests => [:events]}, :lr_contents, :events])
      if @shipper_id.present?
        query = query.where("shipper_id = ?", @shipper_id)
      end
        consignments = query.all
     if @add_pending_pods == true
       query =  Lr.where(:service_provider_id => @current_company_id,  :serving_facility_at_origin_id => @facility_ids, :consignor_address_id => @consignor_address_id).
                                    where(:state => Lr::DELIVERED).
                                    where("ready_for_pickup_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight).
                                    where("NOT EXISTS (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id)", 
                                           Event::POD_COPY_RECEIVED, TransportOrder.to_s).
                                    order('id ASC').
                                    includes([{:quote => :events}, {:manifests => [:events]}, :lr_contents, :events])
      if @shipper_id.present?
        query = query.where("shipper_id = ?", @shipper_id)
      end
        delivered_consignments = query.all
    end

    else
      query =  Lr.where(:service_provider_id => @current_company_id,  :serving_facility_at_origin_id => @facility_ids).
                         where("state in (#{states_str})").
                         where("ready_for_pickup_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight).
                         order('id ASC').
                         includes([{:quote => :events}, {:manifests => [:events]}, :lr_contents, :events])
      if @shipper_id.present?
        query = query.where("shipper_id = ?", @shipper_id)
      end
        consignments = query.all
      if @add_pending_pods == true
       query =  Lr.where(:service_provider_id => @current_company_id,  :serving_facility_at_origin_id => @facility_ids).
                                    where(:state => Lr::DELIVERED).
                                    where("ready_for_pickup_at BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight).
                                    where("NOT EXISTS (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id)", 
                                           Event::POD_COPY_RECEIVED, TransportOrder.to_s).
                                    order('id ASC').
                                    includes([{:quote => :events}, {:manifests => [:events]}, :lr_contents, :events])
      if @shipper_id.present?
        query = query.where("shipper_id = ?", @shipper_id)
      end
        delivered_consignments = query.all
      end
    end

    if @add_pending_pods == true
=begin
      delivered_consignments = delivered_consignments.select do |c|
        pod_event = c.events.detect { |e| e.event_type == Event::POD_COPY_RECEIVED }
        pod_event.blank?
      end
=end
      consignments = (consignments + delivered_consignments).uniq
    end

    consignments = consignments.sort_by(&:id)
=begin
    if @consignment_status == ShipmentSummaryReportForm::BOTH
       consignments = consignments.select { |lr| lr.created? && @start_date <= lr.created_at.to_date && lr.created_at.to_date < @end_date_plus_one }
    else
      dispatched_consignments = consignments.select do |lr|
        manifest_dispatch_date = lr.manifest_dispatch_time.try(:to_date)
        lr_dispatch_date = lr.dispatch_event_occurred_at.try(:to_date)
        (lr_dispatch_date.present? &&
          @start_date <= lr_dispatch_date && lr_dispatch_date < @end_date_plus_one) || 
        (manifest_dispatch_date.present? &&
          @start_date <= manifest_dispatch_date && manifest_dispatch_date < @end_date_plus_one)
      end
      if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
        consignments = dispatched_consignments
      elsif @consignment_status == ShipmentSummaryReportForm::CREATED
        consignments = _consignments - dispatched_consignments
      end
    end
=end

    @my_logger.info "############ Lr size: #{consignments.size}"
    @my_logger.info "############ Lr size: #{consignments.map { |c| c.id}.inspect}"

    @record_array = []
    if @is_detail == true
      @my_logger.info "############ inside detail"
      @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))

      consignments.each do |c|

        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })

        record_obj[CONSIGNMENT_NUMBER] = c.number
        record_obj[CONSIGNMENT_STATUS] = c.readable_state
        if c.consignor_address.present?
          record_obj[CONSIGNOR]          = c.consignor_address.try(:full_name)
        else
          record_obj[CONSIGNOR]          = c.consignor_company.try(:name)
        end
        if c.consignee_address.present?
          record_obj[CONSIGNEE]          = c.consignee_address.try(:full_name)
        else
          record_obj[CONSIGNEE]          = c.consignee_company.try(:name)
        end
        record_obj[READY_FOR_PICKUP_DATE] = get_date(c.ready_for_pickup_at)
        record_obj[TOTAL_WEIGHT]          = "#{c.weight_in_kgs.round(2)} KGs"
        record_obj[VOLUMENTRIC_WEIGHTS]   = "#{c.volumetric_weight_in_kgs.round(2)} KGs"
        record_obj[NO_OF_ITEMS]          = c.number_of_packages.to_s
        record_obj[SERVICE]              = c.service.try(:name)
        if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
          record_obj[DISPATCH_DATE]      = get_date(c.dispatch_time)
          record_obj[DATE]               = record_obj[DISPATCH_DATE]
        else
          record_obj[DATE]               = get_date(c.created_at)
        end

        pod_event = c.events.detect { |e| e.event_type == Event::POD_COPY_RECEIVED }
        record_obj[POD_COPY_RECEIVED] =  pod_event.present? ? 'Yes' : 'No'

        quote = c.quote
        if quote.present?
          record_obj[REQUEST_NUMBER] = 'R' + quote.id.to_s
        end

        add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
      end
      sort_report(@record_array) unless @record_array.empty?
    else
      @sel_record_class = @record_class
      @selected_columns = @ordered_keys

      if @is_summary_by_branch_and_date_and_service == true

        if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
          @my_logger.info "############ summary_by_branch_and_dispatch_date"
          grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{get_date(lr.dispatch_time)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
            record_obj[DISPATCH_DATE]   = get_date(v[0].dispatch_time)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            record_obj[SERVICE] = v[0].service.try(:name)
            @record_array.push record_obj
          end

        else
          @my_logger.info "############ summary_by_branch_and_created_date"
          grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{get_date(lr.created_at)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
            record_obj[CREATION_DATE]   = get_date(v[0].created_at)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            record_obj[SERVICE] = v[0].service.try(:name)
            @record_array.push record_obj
          end
        end

      elsif @is_summary_by_branch_and_date == true

        if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
          @my_logger.info "############ summary_by_branch_and_dispatch_date"
          grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{get_date(lr.dispatch_time)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
            record_obj[DISPATCH_DATE]   = get_date(v[0].dispatch_time)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            @record_array.push record_obj
          end

        else
          @my_logger.info "############ summary_by_branch_and_created_date"
          grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{get_date(lr.created_at)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
            record_obj[CREATION_DATE]   = get_date(v[0].created_at)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            @record_array.push record_obj
          end

        end

      elsif @is_summary_by_branch_and_service == true
        @my_logger.info "############ summary_by_branch"
        grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{lr.state}"}
        keys = grouped.keys.sort
        keys.each do |k|
          v = grouped[k]
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
          number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
          record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
          record_obj[NO_OF_ITEMS] = number_of_items
          record_obj[TOTAL_WEIGHT]= total_weights
          record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
          record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
          record_obj[SERVICE] = v[0].service.try(:name)
          @record_array.push record_obj
        end

      elsif @is_summary_by_branch == true
        @my_logger.info "############ summary_by_branch"
        grouped = consignments.group_by { |lr| "#{lr.serving_facility_at_origin_id} #{lr.state}"}
        keys = grouped.keys.sort
        keys.each do |k|
          v = grouped[k]
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[BRANCH] = v[0].serving_facility_at_origin.try(:name)
          number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
          record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
          record_obj[NO_OF_ITEMS] = number_of_items
          record_obj[TOTAL_WEIGHT]= total_weights
          record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
          record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
          @record_array.push record_obj
        end

      elsif @is_summary_by_consignor_and_date_and_service == true
        if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
          @my_logger.info "############ summary_by_consignor_and_dispatch_date"
          grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{get_date(lr.dispatch_time)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
            record_obj[DISPATCH_DATE]   = get_date(v[0].dispatch_time)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            record_obj[SERVICE] = v[0].service.try(:name)
            @record_array.push record_obj
          end
        else
          @my_logger.info "############ summary_by_consignor_and_created_date"
          grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{get_date(lr.created_at)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
            record_obj[CREATION_DATE]   = get_date(v[0].created_at)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            record_obj[SERVICE] = v[0].service.try(:name)
            @record_array.push record_obj
          end
        end
      elsif @is_summary_by_consignor_and_date == true
        if @consignment_status == ShipmentSummaryReportForm::DISPATCHED
          @my_logger.info "############ summary_by_consignor_and_dispatch_date"
          grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{get_date(lr.dispatch_time)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
            record_obj[DISPATCH_DATE]   = get_date(v[0].dispatch_time)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            @record_array.push record_obj
          end
        else
          @my_logger.info "############ summary_by_consignor_and_created_date"
          grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{get_date(lr.created_at)} #{lr.state}"}
          keys = grouped.keys.sort
          keys.each do |k|
            v = grouped[k]
            record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
            record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
            record_obj[CREATION_DATE]   = get_date(v[0].created_at)
            number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
            record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
            record_obj[NO_OF_ITEMS] = number_of_items
            record_obj[TOTAL_WEIGHT]= total_weights
            record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
            record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
            @record_array.push record_obj
          end
        end
      elsif @is_summary_by_consignor_and_service == true
        @my_logger.info "############ summary_by_consignor"
        grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{lr.state}" }
        keys = grouped.keys.sort
        keys.each do |k|
          v = grouped[k]
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
          number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
          record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
          record_obj[NO_OF_ITEMS] = number_of_items
          record_obj[TOTAL_WEIGHT]= total_weights
          record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
          record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
          record_obj[SERVICE] = v[0].service.try(:name)
          @record_array.push record_obj
        end
      elsif @is_summary_by_consignor == true
        @my_logger.info "############ summary_by_consignor"
        grouped = consignments.group_by { |lr| "#{lr.consignor_address.try(:full_name)} #{lr.state}" }
        keys = grouped.keys.sort
        keys.each do |k|
          v = grouped[k]
          record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          record_obj[CONSIGNOR] = v[0].consignor_address.try(:full_name)
          number_of_consignments, number_of_items, total_weights, total_volumentric_weights = get_aggregate_info(v)
          record_obj[NO_OF_CONSIGNMENTS] = number_of_consignments
          record_obj[NO_OF_ITEMS] = number_of_items
          record_obj[TOTAL_WEIGHT]= total_weights
          record_obj[VOLUMENTRIC_WEIGHTS]= total_volumentric_weights
          record_obj[CONSIGNMENT_STATUS] = v[0].readable_state
          @record_array.push record_obj
        end
      end
    end
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*@selected_columns.map { |k| k.titleize })
    return @record_array
  end

  def my_group_by(methods, array)
    assoc = ActiveSupport::OrderedHash.new
      array.each do |element|
        key = yield(element)
        if assoc.has_key?(key)
          assoc[key] << element
        else
          assoc[key] = [element]
        end
      end
    assoc
  end

  def get_aggregate_info(v)
    number_of_consignments, number_of_items, total_weights, total_volumentric_weights = 0,0,0,0
    v.each do |element|
      number_of_consignments       = number_of_consignments + 1
      number_of_items              = number_of_items + element.number_of_packages
      total_weights                = total_weights + element.weight.to_f
      total_volumentric_weights    = total_volumentric_weights + element.volumetric_weight.to_f
    end
    [number_of_consignments, number_of_items, total_weights.round(2), total_volumentric_weights.round(2)]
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

end
