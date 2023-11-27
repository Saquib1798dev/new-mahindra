require File.expand_path(File.dirname(__FILE__) + "/report_record")
require 'logger'
class RequestStatusReport
  attr_accessor *RequestStatusReportForm::ATTRIBUTES
  attr_reader   :record_array, :ordered_keys, :selected_columns


  REQUEST_NUMBER            = 'request_no'
  REFERENCE_NUMBER          = 'ref_no'
  ORIGIN                    = 'origin'
  CUSTOMER_NAME             = 'customer_name'
  READY_FOR_PICKUP_DATE     = 'ready_for_pickup_date'
  SERVICE_PROVIDER          = 'service_provider'
  SHIPPER                   = 'shipper'
  REQUEST_STATUS            = 'request_status'

  CONSIGNMENT_NUMBER             = 'consignment_no'
  CONSIGNMENT_CREATED_BY         = 'consignment_created_by'
  CONSIGNMENT_CREATION_DATE      = 'consignment_creation_date'
  CONSIGNMENT_PICKUP_DATE        = 'consignment_ready_for_pickup_date'
  CONSIGNMENT_PICKUP_RECORDED_AT = 'consignment_pickup_recorded_at'
  CONSIGNMENT_SERVICE            = 'consignment_service'

  INVOICE_NUMBER            = 'invoice_no'
  INVOICE_VALUE             = 'invoice_value'
  TOTAL_ITEM_QUANTITY       = 'total_items'
  TARE_WEIGHT               = 'tare_weight'
  GROSS_WEIGHT              = 'gross_weight'
  NET_WEIGHT                = 'net_weight'
  CONSIGNMENT_STATUS        = 'consignment_status'

  SECONDARY_TRANSPORTER     = 'secondary_transporter'
  SECONDARY_TARE_WEIGHT     = 'secondary_tare_weight'
  SECONDARY_GROSS_WEIGHT    = 'secondary_gross_weight'
  SECONDARY_NET_WEIGHT      = 'secondary_net_weight'
  DISPATCH_DATE             = 'dispatch_date'

  CONSIGNMENT_ETA_DATE      = 'consignment_eta_date'
  CONSIGNMENT_DELIVERY_DATE = 'consignment_delivery_date'
  ATTACHMENT                = 'document'
  ATTACHMENT_1              = 'document_1'
  ATTACHMENT_2              = 'document_2'
  ATTACHMENT_3              = 'document_3'
  ATTACHMENT_4              = 'document_4'
  ATTACHMENT_5              = 'document_5'

  REPORT_ATTRIBUTES      = [REQUEST_NUMBER, REFERENCE_NUMBER, ORIGIN, CUSTOMER_NAME, READY_FOR_PICKUP_DATE, REQUEST_STATUS]
  ADDITIONAL_ATTRIBUTES  = [SERVICE_PROVIDER, SHIPPER]

  CONSIGNMENT_ATTRIBUTES = [CONSIGNMENT_NUMBER, CONSIGNMENT_CREATED_BY, CONSIGNMENT_CREATION_DATE, CONSIGNMENT_PICKUP_DATE, CONSIGNMENT_PICKUP_RECORDED_AT,
                            INVOICE_NUMBER, INVOICE_VALUE, TOTAL_ITEM_QUANTITY, TARE_WEIGHT, GROSS_WEIGHT, NET_WEIGHT, CONSIGNMENT_STATUS,
                            DISPATCH_DATE, CONSIGNMENT_ETA_DATE, CONSIGNMENT_DELIVERY_DATE, CONSIGNMENT_SERVICE]

  ATTACHMENT_ATTRIBUTES  = [ATTACHMENT_1, ATTACHMENT_2, ATTACHMENT_3, ATTACHMENT_4, ATTACHMENT_5]

  PROCUREMENT_ATTRIBUTES = [SECONDARY_TRANSPORTER, SECONDARY_TARE_WEIGHT, SECONDARY_GROSS_WEIGHT, SECONDARY_NET_WEIGHT]

  DATE_ATTRIBUTES    = [READY_FOR_PICKUP_DATE, CONSIGNMENT_CREATION_DATE, CONSIGNMENT_PICKUP_DATE, CONSIGNMENT_PICKUP_RECORDED_AT, CONSIGNMENT_ETA_DATE, 
                        CONSIGNMENT_DELIVERY_DATE, DISPATCH_DATE]
  TIME_ATTRIBUTES    = []
  NUMERIC_ATTRIBUTES = [INVOICE_VALUE, TOTAL_ITEM_QUANTITY, TARE_WEIGHT, GROSS_WEIGHT, NET_WEIGHT, SECONDARY_TARE_WEIGHT, SECONDARY_GROSS_WEIGHT, SECONDARY_NET_WEIGHT]

  # ALL_ATTRIBUTES    = REPORT_ATTRIBUTES + ITEM_ATTRIBUTES

  def initialize(attributes, user_location=nil)
    @my_logger  = Rails.logger
    @my_logger.info "============================================"
    @my_logger.info "########## attributes: #{attributes.inspect}"

    attributes.each do |k, v|
      send "#{k}=", v
    end

    #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
    selected_columns.select! { |x| x.strip.length > 0 }

    @should_print_attachment_details  = (selected_columns & ATTACHMENT_ATTRIBUTES).present?
    @should_print_procurement_details = (selected_columns & PROCUREMENT_ATTRIBUTES).present? 
    @should_print_consignment_details = @should_print_attachment_details || @should_print_procurement_details || (selected_columns & CONSIGNMENT_ATTRIBUTES).present?  

    @ordered_keys = REPORT_ATTRIBUTES + ADDITIONAL_ATTRIBUTES
    @ordered_keys += ATTACHMENT_ATTRIBUTES  if @should_print_attachment_details
    @ordered_keys += CONSIGNMENT_ATTRIBUTES if @should_print_consignment_details
    @ordered_keys += PROCUREMENT_ATTRIBUTES if @should_print_procurement_details

    @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
    @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))

    @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
    @end_date_plus_one = (@end_date + 1).to_date
#    @service_provider_id = @service_provider_id.to_i if @service_provider_id.present?


    @my_logger.info "########## start_date: #{@start_date.inspect}"
    @my_logger.info "########## end_date: #{@end_date.inspect}"

    prepare_report
  end

  def prepare_report

    status_array = []
    status_array << 'Created'              if @status_created == 'true'
    status_array << 'Assigned'             if @status_assigned == 'true'
    status_array << 'Consignments Created' if @status_consignments_created == 'true'
    status_array << 'Closed'               if @status_closed == 'true'
    @record_array = []

     Quote.where(*build_conditions_array).includes(build_include_array).find_in_batches(:batch_size => 100) do |requests|
      requests = requests.select{|r| r.booked_with_service_provider_id == @service_provider_id.to_i} if @service_provider_id.present?
      requests = requests.select{|r| status_array.include?(r.readable_status)}
  
      @my_logger.info "############ Quote size: #{requests.size}"
      @my_logger.info "############ Quotes: #{requests.map { |q| q.id}.inspect}"
  
      requests.each do |request|
        record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
  
        record_obj[REQUEST_NUMBER]   = "R#{request.id}"
        record_obj[REFERENCE_NUMBER] = "#{request.invoice_number}"
        record_obj[ORIGIN]           = request.origin
        if request.consignor_company_id == @shipper_id.to_i
          record_obj[CUSTOMER_NAME]  = request.consignee_company_name
        elsif request.consignee_company_id == @shipper_id.to_i
          record_obj[CUSTOMER_NAME]  = request.consignor_company_name
        end
  
        record_obj[SHIPPER] = request.requester.try(:name)
        record_obj[READY_FOR_PICKUP_DATE] = get_datetime(request.ready_for_pickup_at)
        record_obj[SERVICE_PROVIDER] = request.booked_with_service_provider.try(:name) if request.is_booked 
        record_obj[REQUEST_STATUS] = request.readable_status
  
        consignments = nil
        consignments = request.lrs if @should_print_consignment_details and request.is_booked
  
        if consignments.present?
          consignments.each do |consignment|
            consignment_record_obj = (consignments.size > 1) ? record_obj.dup : record_obj
  
            consignment_record_obj[CONSIGNMENT_NUMBER] = consignment.number
            consignment_record_obj[CONSIGNMENT_CREATION_DATE] = get_datetime(consignment.created_at)
            consignment_record_obj[CONSIGNMENT_PICKUP_DATE] = get_datetime(consignment.ready_for_pickup_at)
            consignment_record_obj[CONSIGNMENT_PICKUP_RECORDED_AT] = get_datetime(consignment.loading_finished_at)
            consignment_record_obj[INVOICE_NUMBER] = consignment.invoice_number
            consignment_record_obj[INVOICE_VALUE] = consignment.consignment_value
            consignment_record_obj[TOTAL_ITEM_QUANTITY] = consignment.number_of_packages
  
            if consignment.vehicle_weight_records.present?
              weight_record = consignment.vehicle_weight_records.first
              consignment_record_obj[TARE_WEIGHT]  = "#{weight_record.tare_weight} #{weight_record.tare_weight_measure}"
              consignment_record_obj[GROSS_WEIGHT] = "#{weight_record.gross_weight} #{weight_record.gross_weight_measure}"
              consignment_record_obj[NET_WEIGHT]   = weight_record.net_weight_string || "#{consignment.weight} #{consignment.weight_measure}"
            else
              consignment_record_obj[NET_WEIGHT]   = "#{consignment.weight} #{consignment.weight_measure}"
            end
  
            consignment_record_obj[CONSIGNMENT_STATUS] = consignment.readable_state.try(:humanize)
            consignment_record_obj[CONSIGNMENT_ETA_DATE] = get_datetime(consignment.eta)
            consignment_record_obj[CONSIGNMENT_DELIVERY_DATE] = get_datetime(consignment.delivered_at)
            consignment_record_obj[CONSIGNMENT_CREATED_BY] = consignment.creator.try(:name)
            consignment_record_obj[CONSIGNMENT_SERVICE] = consignment.provided_service_option.try(:name)
    
            first_manifest                = consignment.manifests.first
            delivery_to_customer_manifest = consignment.manifests.select { |m| m.is_delivery_to_customer == true }.first
    
            consignment_dispatch_or_pickup_recorded_date = consignment.dispatch_event_occurred_at || consignment.loading_finished_at
            consignment_pickup_ready_date = consignment.ready_for_pickup_at || consignment.created_at
            manifest_dispatch_date, manifest_creation_date = nil, nil
  
            if first_manifest.present?
              dispatch_event = first_manifest.dispatch_event
              if dispatch_event.present?
                manifest_dispatch_date = dispatch_event.occurred_at
              else
                manifest_creation_date = first_manifest.created_at
              end
            end
    
            dispatch_date = nil
            if manifest_dispatch_date.present?
              dispatch_date = manifest_dispatch_date
            elsif consignment_dispatch_or_pickup_recorded_date.present?
              dispatch_date = consignment_dispatch_or_pickup_recorded_date
            elsif manifest_creation_date.present?
              dispatch_date = manifest_creation_date
            elsif consignment_pickup_ready_date.present?
              dispatch_date = consignment_pickup_ready_date
            end
            delivery_date = consignment.delivered_at
            if delivery_date && dispatch_date > delivery_date
              dispatch_date = delivery_date
            end
    
            consignment_record_obj[DISPATCH_DATE] = get_datetime(dispatch_date)
    
            if @should_print_attachment_details == true
              consignment.attachments[0..4].each_with_index do |attachment, index|
                consignment_record_obj["#{ATTACHMENT}_#{index+1}"] = attachment.document_type.try(:humanize)
              end
            end
    
            if @should_print_procurement_details == true
              challan = nil
              if consignment.secondary_transport_order.is_a?(Challan)
                challan               = consignment.secondary_transport_order
              elsif delivery_to_customer_manifest.present?
                challan               = delivery_to_customer_manifest.procurement_request.try(:challan)
              elsif consignment.procurement_response.present?
                consignment_record_obj[SECONDARY_TRANSPORTER] = consignment.procurement_response.try(:service_provider).try(:name)
              end
              if challan.present?
                consignment_record_obj[SECONDARY_TRANSPORTER]  = challan.service_provider.try(:name)
                if challan.vehicle_weight_records.present?
                  weight_record = challan.vehicle_weight_records.first
                  consignment_record_obj[SECONDARY_TARE_WEIGHT]  = "#{weight_record.tare_weight} #{weight_record.tare_weight_measure}"
                  consignment_record_obj[SECONDARY_GROSS_WEIGHT] = "#{weight_record.gross_weight} #{weight_record.gross_weight_measure}"
                  consignment_record_obj[SECONDARY_NET_WEIGHT]   = weight_record.net_weight_string || "#{challan.weight} #{challan.weight_measure}"
                else
                  consignment_record_obj[SECONDARY_NET_WEIGHT]   = "#{challan.weight} #{challan.weight_measure}"
                end
              end
            end # end of print detailed report
            add_report_obj_for_selected_col_to_record_array(@record_array, consignment_record_obj, @sel_record_class, selected_columns)
          end # consignments loop
        else
          add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
        end # end of consignments.present? 
      end # end of requests loop
    end
    sort_report(@record_array) unless @record_array.empty?
  end

  def sort_type(attribute)
    case 
      when DATE_ATTRIBUTES.include?(attribute)    then :date 
      when TIME_ATTRIBUTES.include?(attribute)    then :time 
      when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
      else :string 
    end
  end

  def generate_report # for html view
    @record_array.unshift @sel_record_class.new(*selected_columns.map { |k| k.titleize })
    return @record_array
  end

  def build_conditions_array

    conditions, values = "", []
    if @date_type == RequestStatusReportForm::CREATED_DATE
      conditions << "created_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    else @date_type == RequestStatusReportForm::READY_FOR_PICKUP_DATE
      conditions << "ready_for_pickup_at BETWEEN ? AND ?"
      values << @start_date.midnight
      values << @end_date_plus_one.midnight
    end

    if @shipper_id.present?
      conditions << " AND requester_id = ?"
      values << @shipper_id
    end

    if @service_provider_id.present?
      conditions << " AND is_booked = ?"
      values << true

# Tried to make the fetch&filter faster. But this is actually making report slower. Will need to investigate further
#      conditions << " AND exists (select '1' from responses where responses.request_id = requests.id and responses.is_booked = ? and responses.service_provider_id = ?)"
#      values << true << @service_provider_id
    end

    cond_array = [] << conditions
    cond_array = cond_array + values
    cond_array
  end

  def build_include_array
    include_array = []
    include_array << :requester
    include_array << {:quote_service_provider_responses => [:service_provider]}

    if @should_print_consignment_details
      arr = []
      arr << :vehicle_weight_records
      arr << :events
      arr << :attachments if @should_print_attachment_details
      procurement_hash = {:procurement_request => [:challans, :lrs]}
      arr << (@should_print_procurement_details ? [procurement_hash, {:manifests => [procurement_hash, :events]}] : {:manifests => :events})
      include_array << {:lrs => arr}
    end
    include_array
  end

  def generate_header
    @sel_record_class.new(*selected_columns.map { |k| k.titleize })
  end
end
