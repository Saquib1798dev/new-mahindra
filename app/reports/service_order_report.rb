      require File.expand_path(File.dirname(__FILE__) + "/report_record")
      require 'logger'
      class ServiceOrderReport
        include AdditionalCharges
        attr_accessor *ServiceOrderReportForm::ATTRIBUTES
        attr_reader   :record_array, :ordered_keys, :selected_columns

        START_DATE                 = 'start_date'
        REQUESTED_COMPLETION_DATE  = 'requested_completion_date'
        ACTUAL_COMPLETION_DATE     = 'actual_completion_date'
        EFFECTIVE_START_DATE       = 'effective_start_date'
        EFFECTIVE_END_DATE         = 'effective_end_date'
        CREATED_AT                 = 'created_at'

        SERVICE_ORDER_CATEGORY     = 'service_category'
        SERVICE_OPTION_ID          = 'provided_service_option_id'
        SERVICE_OPTION_NAME        = 'service'
        SERVICE_ORDER_STATUS       = 'status'
        SERVICE_ORDER_CATEGORY_ID  ='service_category_id'

        SERVICE_ORDER_CUSTOMER     = 'customer_id'
        SERVICE_ORDER_VENDOR       = 'service_provider_id'
        SERVICE_ORDER_FACILITY     = 'facility_id'


        REFERENCE_1               = 'ref_1'
        REFERENCE_2               = 'ref_2'
        REFERENCE_3               ='ref_3'
        REFERENCE_4               = 'ref_4'
        REFERENCE_5               ='ref_5'

        PROVIDED_FOR              = 'provided_for'
        SERVICE_ORDER_NUMBER      = 'service_order_number'
        VENDOR_NAME               = 'vendor_name'
        CUSTOMER_NAME             = 'customer_name'
        FACILITY_NAME             = 'facility_name'
        FACILITY_CODE             = 'facility_code'
        EXECUTED_FACILITY_NAME    = 'excecuted_facility_name'
        CUSTOMER_REFERENCE        = 'customer_reference'
        VENDOR_REFERENCE          = 'vendor_reference'
        CREATED_BY                = 'created_by'
        NOTES                     = 'notes'
        CUSTOMER_BILL_PAYMENT_TYPE= 'customer_bill_payment_type'
        VENDOR_BILL_PAYMENT_TYPE  = 'vendor_bill_payment_type'
        TOTAL_CUSTOMER_CHARGES    = 'total_customer_charges'
        TOTAL_VENDOR_CHARGES      = 'total_vendor_charges'
        CUSTOMER_INVOICE_NUMBER   = 'customer_invoice_number'
        VENDOR_INVOICE_NUMBER     = 'vendor_invoice_number'
        CUSTOMER_INVOICE_STATUS   = 'customer_invoice_status'
        VENDOR_INVOICE_STATUS     = 'vendor_invoice_status'




        SELECTED_ATTRIBUTES = [SERVICE_ORDER_NUMBER, PROVIDED_FOR,SERVICE_ORDER_CATEGORY, 
                              SERVICE_OPTION_NAME, REQUESTED_COMPLETION_DATE,
                              START_DATE,  ACTUAL_COMPLETION_DATE, SERVICE_ORDER_STATUS,
                              CUSTOMER_NAME, CUSTOMER_REFERENCE, 
                              VENDOR_NAME, VENDOR_REFERENCE
                              ]

        ALL_ATTRIBUTES   = [SERVICE_ORDER_NUMBER, PROVIDED_FOR,SERVICE_ORDER_CATEGORY, 
                              SERVICE_OPTION_NAME, REQUESTED_COMPLETION_DATE,
                              START_DATE,  ACTUAL_COMPLETION_DATE, SERVICE_ORDER_STATUS,
                              CUSTOMER_NAME, CUSTOMER_REFERENCE, 
                              VENDOR_NAME, VENDOR_REFERENCE, 
                              EFFECTIVE_START_DATE, EFFECTIVE_END_DATE,
                              CREATED_AT, CREATED_BY,NOTES,
                              REFERENCE_1, REFERENCE_2, REFERENCE_3,
                              FACILITY_NAME,FACILITY_CODE,
                              TOTAL_VENDOR_CHARGES, TOTAL_CUSTOMER_CHARGES,
                              CUSTOMER_INVOICE_NUMBER, VENDOR_INVOICE_NUMBER, CUSTOMER_INVOICE_STATUS,
                              VENDOR_INVOICE_STATUS, CUSTOMER_BILL_PAYMENT_TYPE, VENDOR_BILL_PAYMENT_TYPE                  
                              ]

        
        ## for sorting
        DATE_ATTRIBUTES     = [ START_DATE, ACTUAL_COMPLETION_DATE,  REQUESTED_COMPLETION_DATE, EFFECTIVE_END_DATE, EFFECTIVE_START_DATE]
        NUMERIC_ATTRIBUTES = [TOTAL_CUSTOMER_CHARGES, TOTAL_VENDOR_CHARGES]
        
        TOTALABLE_ATTRIBUTES = [TOTAL_CUSTOMER_CHARGES, TOTAL_VENDOR_CHARGES]
       

        def initialize(attributes, user=nil)
          
          @my_logger  = Rails.logger
          log_time "============================================"
          log_time "########## attributes: #{attributes.sort.inspect}"
          
          log_time "initializing"
          attributes.each do |k, v|
            send "#{k}=", v
          end

          #https://github.com/rails/rails/commit/faba406fa15251cdc9588364d23c687a14ed6885  Commit needs this removal of blanks from selected columns
          selected_columns.select! { |x| x.strip.length > 0 }
       
          @should_print_detailed_report = (selected_columns - SELECTED_ATTRIBUTES).present?
          @ordered_keys = @should_print_detailed_report ? ALL_ATTRIBUTES : SELECTED_ATTRIBUTES

          ############
          @record_class = ReportRecord.new(*@ordered_keys.map(&:to_sym))
          @sel_record_class = ReportRecord.new(*selected_columns.map(&:to_sym))
          ############
          @user_location = user.facility
          @start_date, @end_date = get_date_range(@date_range_type, @start_date, @end_date)
          @end_date_plus_one = (@end_date + 1).to_date


          log_time "initializtion done, prepare report now"
          prepare_report(@user_location)
          log_time "REPORT Preparation complete"
        end

        def prepare_report(user_location)

          @record_array = []
          @completed_so = 'true' if @inprogress_so != 'true' && @created_so != 'true' && 
          @canceled_so != 'true'

          states = []
          states += [SupplementaryServiceOrder::STATUS_CREATED] if @created_so == 'true'
          states += [SupplementaryServiceOrder::STATUS_IN_PROGRESS] if @inprogress_so == 'true'
          states += [SupplementaryServiceOrder::STATUS_COMPLETED] if @completed_so == 'true'
          states += [SupplementaryServiceOrder::STATUS_CANCELED] if @canceled_so == 'true'
          

          states_str = states.map { |state| "'#{state}'" }.join(', ')


          query = SupplementaryServiceOrder.joins(:service).where("services.service_category_id = ?", @service_category_id)
          query = query.where("supplementary_service_orders.provided_service_option_id = ? AND supplementary_service_orders.status in (#{states_str}) ", @provided_service_option_id)
          query = query.where("supplementary_service_orders.service_provider_id = ?", @service_provider_id) if @service_provider_id.present?
          query = query.where("supplementary_service_orders.customer_id = ?", @customer_id) if @customer_id.present?
          query = query.where("supplementary_service_orders.facility_id = ?", @facility_id) if @facility_id.present?
          query1 = SupplementaryServiceOrder.joins(:customer_supplementary_service_order_bill).where("payment_mode = ?", @customer_bill_payment_type).pluck('supplementary_service_orders.id') if @customer_bill_payment_type.present?
          query2 = SupplementaryServiceOrder.joins(:vendor_supplementary_service_order_bill).where("payment_mode = ?", @vendor_bill_payment_type).pluck('supplementary_service_orders.id') if @vendor_bill_payment_type.present?
          
          query = case @date_type
            when ServiceOrderReportForm::START_DATE then query.where("start_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
            when ServiceOrderReportForm::REQUESTED_COMPLETION_DATE then query.where("requested_completion_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
            when ServiceOrderReportForm::ACTUAL_COMPLETION_DATE then query.where("actual_completion_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
            when ServiceOrderReportForm::EFFECTIVE_START_DATE then query.where("applicable_start_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
            when ServiceOrderReportForm:: EFFECTIVE_END_DATE then query.where("applicable_end_date BETWEEN ? AND ?", @start_date.midnight, @end_date_plus_one.midnight)
          end

          _preload_array = [{provided_service_option: {provided_service: {service: :service_category}}}, :customer, :service_provider]
          if @should_print_detailed_report == true
            _preload_array += [:creator, :facility]
            _preload_array += [customer_supplementary_service_order_bill: {invoice: [:transport_orders_with_charges, :invoice_charge_line_items, {transport_order_contract: {provided_service_option: :service}}, {transport_order_contracts: {provided_service_option: :service}}]}] if selected_columns.include?(TOTAL_CUSTOMER_CHARGES)
            _preload_array += [vendor_supplementary_service_order_bill: {invoice: [:transport_orders_with_charges, :invoice_charge_line_items, {transport_order_contract: {provided_service_option: :service}}, {transport_order_contracts: {provided_service_option: :service}}]}] if selected_columns.include?(TOTAL_VENDOR_CHARGES)
          end

          query = query.preload(_preload_array)

          total_record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
          if totalable_columns.present? && totalable_columns.size > 0
            totalable_columns.each { |totalable_column| total_record_obj[totalable_column] = 0.0 if total_record_obj.respond_to?("#{totalable_column}=")}
          end

          query = query.pluck('supplementary_service_orders.id')
       
          query = query & query1 if !query1.nil? 
          query = query & query2 if !query2.nil? 
          query.each_slice(500) do |batch_ids|
            SupplementaryServiceOrder.where(id: batch_ids).preload(_preload_array).each do |c|

                  record_obj = @record_class.new(*@ordered_keys.map { |k| '' })
                  record_obj[SERVICE_ORDER_NUMBER] = c.number
                  record_obj[SERVICE_ORDER_STATUS] = c.status
                  record_obj[SERVICE_ORDER_CATEGORY] = c.service_category_name
                  record_obj[SERVICE_OPTION_NAME] = c.provided_service_option_name if c.provided_service_option_name.present?

                  record_obj[START_DATE] = get_date(c.start_date) if c.start_date.present?
                  record_obj[ACTUAL_COMPLETION_DATE] = get_date(c.actual_completion_date) if c.actual_completion_date.present?
                  record_obj[REQUESTED_COMPLETION_DATE] = get_date(c.requested_completion_date) if c.requested_completion_date.present?
                  
                  record_obj[CUSTOMER_NAME] = c.customer_name
                  record_obj[CUSTOMER_REFERENCE] = c.customer_reference
                  record_obj[VENDOR_REFERENCE] = c.vendor_reference
                  record_obj[VENDOR_NAME] = c.service_provider_name
                  
                  
                  record_obj[PROVIDED_FOR] = c.provided_for_summary if c.provided_for_summary.present?
                  

                  if @should_print_detailed_report == true
                    record_obj[EFFECTIVE_START_DATE] = get_date(c.applicable_start_date) if c.applicable_start_date.present?
                    record_obj[EFFECTIVE_END_DATE] = get_date(c.applicable_end_date) if c.applicable_end_date.present?
                    record_obj[CREATED_AT] = get_datetime(c.created_at)
                    record_obj[CREATED_BY] = c.creator&.name if c.creator.present?
                    record_obj[NOTES] = c.notes 
                    record_obj[FACILITY_NAME] = c.facility_name if c.facility_name.present?
                    record_obj[FACILITY_CODE] = c&.facility&.code 
                    record_obj[REFERENCE_1]   = c.ref_1
                    record_obj[REFERENCE_2]   = c.ref_2
                    record_obj[REFERENCE_3]   = c.ref_3
                    record_obj[CUSTOMER_INVOICE_NUMBER]  = c.customer_supplementary_service_order_bill&.invoice&.display_invoice_number if c.customer_supplementary_service_order_bill.present?
                    record_obj[VENDOR_INVOICE_NUMBER]    = c.vendor_supplementary_service_order_bill&.invoice&.display_invoice_number if c.vendor_supplementary_service_order_bill.present?
                    record_obj[TOTAL_CUSTOMER_CHARGES]   = c.customer_supplementary_service_order_bill.present? ? number_to_currency(c.customer_supplementary_service_order_bill.charges.map{|name, value| value.to_f}.sum) :0.0
                    record_obj[TOTAL_VENDOR_CHARGES]     = c.vendor_supplementary_service_order_bill.present? ? number_to_currency(c.vendor_supplementary_service_order_bill.charges.map{|name, value| value.to_f}.sum) :0.0
                    record_obj[CUSTOMER_INVOICE_STATUS]  = c.customer_supplementary_service_order_bill&.invoice_status&.humanize if c.customer_supplementary_service_order_bill.present?
                    record_obj[VENDOR_INVOICE_STATUS]    = c.vendor_supplementary_service_order_bill&.invoice_status&.humanize if c.vendor_supplementary_service_order_bill.present?
                    record_obj[CUSTOMER_BILL_PAYMENT_TYPE] = (c.customer_supplementary_service_order_bill&.payment_mode == "foc"? c.customer_supplementary_service_order_bill&.payment_mode&.humanize&.upcase : c.customer_supplementary_service_order_bill&.payment_mode&.humanize) if c.customer_supplementary_service_order_bill.present?
                    record_obj[VENDOR_BILL_PAYMENT_TYPE] = (c.vendor_supplementary_service_order_bill&.payment_mode == "foc"? c.vendor_supplementary_service_order_bill&.payment_mode&.humanize&.upcase : c.vendor_supplementary_service_order_bill&.payment_mode&.humanize) if c.vendor_supplementary_service_order_bill.present?
                  end
                  
                  log_time "add_report_obj_for_selected_col_to_record_array record_obj" do 
                    add_report_obj_for_selected_col_to_record_array(@record_array, record_obj, @sel_record_class, selected_columns)
                  end

                  if totalable_columns.present? && totalable_columns.size > 0
                    log_time "generate totals" do 
                      totalable_columns.each { |totalable_column| total_record_obj[totalable_column] += (@record_array.last[totalable_column].is_a?(String) ? 
                                              @record_array.last[totalable_column].gsub(',','').to_f : @record_array.last[totalable_column].to_f) if total_record_obj.respond_to?("#{totalable_column}=") }
                    end
                  end
            end
          end
          
          if totalable_columns.present? && totalable_columns.size > 0
            log_time "add_report_obj_for_selected_col_to_record_array total_record_obj" do 
              add_report_obj_for_selected_col_to_record_array(@record_array, total_record_obj, @sel_record_class, selected_columns)
            end
          end
       
        end

        def sort_type(attribute)
          case 
            when DATE_ATTRIBUTES.include?(attribute)    then :date 
            when NUMERIC_ATTRIBUTES.include?(attribute) then :number 
            else :string 
          end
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
          start_time = Time.current
          yield if block_given?
          end_time = Time.current
          if (end_time - start_time > 1.0e-5)
            @my_logger.debug("#{str} : @ " + end_time.to_s + ", Time Taken(" + (end_time - start_time).to_s + ")")
          else 
            @my_logger.debug("#{str} : @ " + end_time.to_s)
          end
          @my_logger.debug("GC Stats :" + GC.stat.to_s)
        end
      end

