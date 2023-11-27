require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class ConsignmentContentReport

  attr_accessor *ConsignmentContentReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns

  PICKUP_BRANCH             = 'pickup_branch'
  CONSIGNMENT_NUMBER        = 'consignment_no'
  CONSIGNMENT_REF1          = 'consignment_ref_1'
  INVENTORY_REFERENCE       = 'inventory_reference'
  PRODUCT_INVOICE           = 'product_invoice'
  READY_FOR_PICKUP_DATE     = 'ready_for_pickup_date'
  CONSIGNEE_COMPANY_NAME    = 'consignee_company_name'
  CONSIGNEE_NAME            = 'consignee_name'
  CONSIGNEE_PHONE           = 'consignee_phone'
  CONSIGNEE_CITY            = 'consignee_city'
  CONSIGNEE_FACILITY_CODE   = 'consignee_facility_code'
  CONSIGNOR_COMPANY_NAME    = 'consignor_company_name'
  CONSIGNOR_NAME            = 'consignor_name'
  CONSIGNOR_PHONE           = 'consignor_phone'
  CONSIGNOR_CITY            = 'consignor_city'
  CONSIGNOR_FACILITY_CODE   = 'consignor_facility_code'
  DELIVERY_ORDER_NUMBER     = 'delivery_order_number'
  DELIVERY_DATE             = 'delivery_date'
  DISPATCH_DATE             = 'dispatch_date' 
  STATUS                    = 'status'
  UNITS                     = 'units'
  UNIT_TYPE                 = 'unit_type'
  PRODUCT_CATEGORY          = 'product_category'
  PRODUCT_ID                = 'product_id_'
  ITEM_NAME                 = 'item_name'
  ITEM_DESCRIPTION          = 'item_description'
  WEIGHT                    = 'weight'
  WEIGHT_MEASURE            = 'weight_measure'
  HEIGHT                    = 'height'
  BREADTH                   = 'breadth'
  LENGTH                    = 'length'
  DIMENSION                 = 'dimension_UOM'
  LR_CHARGE                 = 'lr_charge'
  FOOD_CHARGE               = 'food_charge'
  HSD_CHARGE                = 'hsd_charge'
  TOLL_CHARGE               = 'toll_tax'
  MISCELLANEOUS_CHARGE      = 'misc_charges'
  LOGISTICS_COST_PER_UNIT   = 'logistics_cost_per_unit'
  CONTENT_COST              = 'content_cost'
  TOTAL_LR_COST             = 'total_lr_cost'

  REPORT_ATTRIBUTES = [CONSIGNMENT_NUMBER, PICKUP_BRANCH, CONSIGNMENT_REF1, INVENTORY_REFERENCE, PRODUCT_INVOICE, READY_FOR_PICKUP_DATE, CONSIGNEE_FACILITY_CODE, CONSIGNEE_COMPANY_NAME, CONSIGNEE_PHONE, PRODUCT_CATEGORY, PRODUCT_ID, ITEM_NAME, ITEM_DESCRIPTION, WEIGHT, WEIGHT_MEASURE, UNITS, UNIT_TYPE, LOGISTICS_COST_PER_UNIT, CONTENT_COST, TOTAL_LR_COST, STATUS, DELIVERY_ORDER_NUMBER, DISPATCH_DATE, DELIVERY_DATE]

  ALL_ATTRIBUTES = [CONSIGNMENT_NUMBER, CONSIGNEE_COMPANY_NAME, CONSIGNEE_NAME, CONSIGNEE_PHONE, CONSIGNEE_CITY, CONSIGNEE_FACILITY_CODE, CONSIGNOR_COMPANY_NAME, CONSIGNOR_NAME, CONSIGNOR_PHONE, CONSIGNOR_CITY, CONSIGNOR_FACILITY_CODE, DELIVERY_ORDER_NUMBER, DISPATCH_DATE, DELIVERY_DATE, PICKUP_BRANCH, ITEM_NAME, ITEM_DESCRIPTION, WEIGHT, WEIGHT_MEASURE, HEIGHT,BREADTH,LENGTH,DIMENSION, CONSIGNMENT_REF1, PRODUCT_INVOICE, READY_FOR_PICKUP_DATE, UNITS, UNIT_TYPE, PRODUCT_CATEGORY, PRODUCT_ID, STATUS, LOGISTICS_COST_PER_UNIT, CONTENT_COST, TOTAL_LR_COST, LR_CHARGE, FOOD_CHARGE, HSD_CHARGE, TOLL_CHARGE, MISCELLANEOUS_CHARGE, INVENTORY_REFERENCE]


  def initialize(attributes, user=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    selected_columns.select! { |x| x.strip.length > 0 }
    @ordered_keys = ALL_ATTRIBUTES

    ############
    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
    ############
    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date

    current_company = Company.find(@current_company_id)
    @user_location = user.facility
    @provided_services_and_options = Hash.new
    current_company.provided_service_options.includes(provided_service: :service).map{|ps| @provided_services_and_options[ps.id] = [ps.name, ps.provided_service.name] }

    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"
    @my_logger.info "initializtion done, prepare report now"
    prepare_report(@user_location)
    @my_logger.info "REPORT Preparation complete"

  end

  def prepare_report(user_location)

    @record_array = []
    @delivered_consignments = 'true' if @created_consignments != 'true' && @dispatched_consignments != 'true' && @delivered_consignments != 'true'

    states = []
    states += [Lr::CREATED, Lr::PICKUP_RECORDED] if @created_consignments == 'true'
    states += [Lr::DISPATCHED] if @dispatched_consignments == 'true'
    states += [Lr::DELIVERED] if @delivered_consignments == 'true'

    states_str = states.map { |state| "'#{state}'" }.join(', ')

    conditions = "service_provider_id = ? AND state in (#{states_str}) "
    values = [@current_company_id]

    if @shipper_id.present?
      conditions << " AND shipper_id = ?"
      values << @shipper_id
    end

    if @consignor_facility_name.present? and @consignor_company_id.present?
      conditions << " AND consignor_company_id = ? AND consignor_address_id = ?"
      values <<  @consignor_company_id
      values << @consignor_address_id
    end

    if @consignee_facility_name.present? and @consignee_company_id.present?
      conditions << " AND consignee_company_id = ? AND consignee_address_id = ?"
      values <<  @consignee_company_id
      values << @consignee_address_id
    end

    if @date_type == DeliveryReportForm::DELIVERY_DATE
      conditions << " AND delivered_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryReportForm::DELIVERY_RECORDED_DATE
      conditions << " AND exists (select '1' from events where event_type = ? AND eventable_type = ? AND eventable_id = transport_orders.id AND created_at BETWEEN ? AND ?)"
      values << Event::DELIVERED
      values << TransportOrder.to_s
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryReportForm::READY_FOR_PICKUP_DATE
      conditions << " AND ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryReportForm::DISPATCH_DATE
      conditions << " AND dispatch_date BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    elsif @date_type == DeliveryReportForm::CREATED_DATE
      conditions << " AND created_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    cond_array = [] << conditions
    cond_array = cond_array + values

    relations_to_preload = [:events, {lr_contents: {product: :product_category}}, :provided_service, :secondary_transport_orders, :serving_facility_at_origin, :cost_contributers, :consignee_address]

    lr_ids = Lr.where(*cond_array).select(:id).map(&:id).sort
    lr_ids.each_slice(400) do |batch|
      lrs = Lr.where(id: batch).preload(relations_to_preload).all
  
      lrs.each do |lr|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
        consignment_dispatch_or_pickup_recorded_date = lr.dispatch_event_occurred_at || lr.loading_finished_at
        consignment_pickup_ready_date = lr.ready_for_pickup_at || lr.created_at
        consignment_permit_hold_removed_at = lr.permit_hold_removed_at
        consignment_material_hold_removed_at = lr.material_hold_removed_at
  
        dispatch_date = nil
        if consignment_dispatch_or_pickup_recorded_date.present?
          dispatch_date = consignment_dispatch_or_pickup_recorded_date
        elsif consignment_pickup_ready_date.present?
          dispatch_date = consignment_pickup_ready_date
        end
  
        delivery_date = lr.try(:delivered_at)
        if delivery_date.present? and dispatch_date > delivery_date
          dispatch_date = delivery_date
        end
  
        lr.display_lr_contents.each do |lr_cont|
          record_obj[CONSIGNMENT_NUMBER]      = lr.try(:number).to_s
          record_obj[CONSIGNMENT_REF1]        = lr.try(:ref1)
          record_obj[INVENTORY_REFERENCE]     = lr_cont.try(:inventory_reference)
          record_obj[CONSIGNEE_COMPANY_NAME]  = lr.try(:consignee_company_name)
          record_obj[CONSIGNEE_NAME]          = lr.try(:consignee_name)
          record_obj[CONSIGNEE_PHONE]         = lr.try(:consignee_phone)
          record_obj[CONSIGNEE_CITY]          = lr.try(:consignee_city)
          record_obj[CONSIGNEE_FACILITY_CODE] = lr.try(:consignee_facility_code)
  
          record_obj[CONSIGNOR_COMPANY_NAME]  = lr.try(:consignor_company_name)
          record_obj[CONSIGNOR_NAME]          = lr.try(:consignor_name)
          record_obj[CONSIGNOR_PHONE]         = lr.try(:consignor_phone)
          record_obj[CONSIGNOR_CITY]          = lr.try(:consignor_city)
          record_obj[CONSIGNOR_FACILITY_CODE] = lr.try(:consignor_facility_code)
  
          lr_content_weight_measure           = lr_cont&.weight_measure.presence || lr_cont&.unit_weight_measure.presence || Request::KGS
          lr_content_weight_in_kgs            = lr_cont&.weight_in_kgs_from_content.to_f
          lr_content_weight                   = TranstechHelper.convert_weight(Request::KGS, lr_content_weight_in_kgs, lr_content_weight_measure)
          lr_total_charge                     = lr.try(:total_charge).to_f
          lr_weight_from_lr_content           = lr.lr_contents.map{|lrc| lrc&.weight_in_kgs_from_content.to_f*lrc&.units.to_f}.sum
          lr_cont_units                       = lr_cont.try(:units)
          
          record_obj[DELIVERY_ORDER_NUMBER]   = lr_cont.try(:delivery_order_number)
          record_obj[DISPATCH_DATE]           = get_date(lr.dispatch_date)
          record_obj[DELIVERY_DATE]           = get_date(delivery_date)
          record_obj[PICKUP_BRANCH]           = lr.serving_facility_at_origin.try(:name)
          record_obj[READY_FOR_PICKUP_DATE]   = lr.try(:ready_for_pickup_at).to_date    
          record_obj[PRODUCT_INVOICE]         = lr.try(:invoice_number) 
          record_obj[UNITS]                   = lr_cont_units
          record_obj[UNIT_TYPE]               = lr_cont&.unit_type
          record_obj[ITEM_NAME]               = lr_cont.try(:product).try(:name)
          record_obj[ITEM_DESCRIPTION]        = lr_cont&.product_name.presence || lr_cont&.product&.description
          record_obj[PRODUCT_CATEGORY]        = lr_cont.try(:product_category).try(:name)
          record_obj[PRODUCT_ID]              = lr_cont.try(:product_id)
          record_obj[STATUS]                  = lr.try(:status)
          record_obj[WEIGHT]                  = lr_content_weight
          record_obj[WEIGHT_MEASURE]          = lr_content_weight_measure
          record_obj[HEIGHT]                  = lr_cont.try(:height).to_f if selected_columns.include?("height")
          record_obj[LENGTH]                  = lr_cont.try(:length).to_f if selected_columns.include?("length")
          record_obj[BREADTH]                 = lr_cont.try(:width).to_f if selected_columns.include?("breadth")
          record_obj[DIMENSION]               = lr_cont.try(:uom) if selected_columns.include?("dimension_UOM")
  
          logistic_cost                       = lr_weight_from_lr_content > 0 ? lr_total_charge *(lr_content_weight_in_kgs.to_f)/lr_weight_from_lr_content : 0
          record_obj[TOTAL_LR_COST]           = lr_total_charge.round(2)
          record_obj[LOGISTICS_COST_PER_UNIT] = logistic_cost.round(2)
          record_obj[CONTENT_COST]            = (lr_cont_units.to_f*logistic_cost.to_f).round(2)
  
          delivery     = lr.cost_contributers.select(&:is_delivery).sort_by(&:created_at).compact.last
          u_weight     = (lr_cont.try(:b_weight) || lr_cont.try(:product).try(:unit_weight).to_f * lr_cont.try(:units)).to_f
          weight       = lr.lr_contents.map{|lrc| lrc.try(:b_weight) || lrc.try(:product).try(:unit_weight).to_f * lrc.try(:units) }
          weight       = weight.map(&:to_f).sum
          wt_per_unit  = (u_weight/weight/lr_cont.try(:units).to_f)
          percent      = (delivery.nil? ? 0 : delivery.cost_percentage.to_f/100).to_f
  
          hsd_total    = delivery.present? ? delivery.try(:cost_contributer).charge_for(Lr::HSD_CHARGE[:description]).to_f * percent * wt_per_unit : 0
          food_total   = delivery.present? ? delivery.try(:cost_contributer).charge_for(Lr::FOOD_CHARGE[:description]).to_f * percent * wt_per_unit : 0
          lr_charge    = delivery.present? ? delivery.try(:cost_contributer).try(:lr_charge) * percent : 0
          misc_charge  = delivery.present? ? delivery.try(:cost_contributer).charge_for(Lr::MISCELLANEOUS_CHARGE[:description]).to_f * percent * wt_per_unit : 0
          toll_charge  = delivery.present? ? delivery.try(:cost_contributer).charge_for(Lr::TOLL_CHARGE[:description]).to_f * percent * wt_per_unit : 0
  
          record_obj[LR_CHARGE]            = number_to_currency(lr_charge)
          record_obj[HSD_CHARGE]           = number_to_currency(hsd_total)
          record_obj[FOOD_CHARGE]          = number_to_currency(food_total)
          record_obj[MISCELLANEOUS_CHARGE] = number_to_currency(misc_charge)
          record_obj[TOLL_CHARGE]          = number_to_currency(toll_charge)

          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
        end
      end
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end

  def sort_type(attribute)
    :string
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    #############
    return @record_array
  end

end
