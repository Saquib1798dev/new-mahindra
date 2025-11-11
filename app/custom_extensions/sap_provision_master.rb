require 'http_sender'
class SapProvisionMaster
  attr_accessor :sap_params, :user

  def sap_params
    return @sap_params if @sap_params
      begin
        _params = YAML.load_file('app/custom_extensions/sap_attributes.yml')
      rescue
        puts("########## Unable to load sap integration config (SAP PARAMS)")
        Rails.logger.info("########## Unable to load sap integration (SAP-PARAMS) config")
        _params = Hash.new
      end
    @sap_params = _params
  end

  def user
    @user ||= User.find_by_login("sap_api")
  end

  def provision_url
    @provision_url ||= sap_params[:provision_url]
    Rails.logger.warn("SAP | No URL specified for Cost Provision") unless @provision_url.present?
    @provision_url.presence || ""
  end

  def reverse_url
    @reverse_url ||= sap_params[:revise_url]
    Rails.logger.warn("SAP | No URL specified for Reverse Provision") unless @reverse_url.present?
    @reverse_url.presence || ""
  end

  def mll
    mll ||= Company.find_by_id(2)
  end

  def bulk_provision
    Rails.logger.info("SAP Bulk POST Started #{Time.now}")
    if SidekiqWorker.is_worker_active?(SapProvisionMasterBulkProvisionCallWorker)
      Rails.logger.info("SapProvisionMaster---bulk_provision---SapProvisionMasterBulkProvisionCallWorker---")
      150000.times { |l| SapProvisionMasterBulkProvisionCallWorker.set(queue: 'addnl').perform_async("1753#{l}") }
    else
      Rails.logger.info("SapProvisionMaster---bulk_provision---DelayedJob---")
      150000.times { |l| send_later_with_options({queue: 'load_test'}, :bulk_provision_call, "1753#{l}") }
    end
  end

  def bulk_provision_call(number)
    File.open("/tmp/bulk_provisioning.csv", "a+") do |file| 
      #if "Sat, 25 Jul 2020".to_date == Date.today
      revenue_json = { "Record":[{ "EVENT":"PST", "SRC_SYS":"SIPX", "TRN_BATCHID": "#{number}","CO_CODE":1022, "DOC_DATE": 20200730,
                 "POST_DATE":20200730, "HEAD_CURR":"INR", "DOC_TYPE":"ZD", 
                 "ITEM_DETAILS":[{ "GL_ID":"4000000030","INTRNL_ORDR": "40000004", "ITEM_TEXT":"Text2", "BASE_TYPE":"SHIPXLR",
                                   "BASE_TRANSACTION": "LLrXYA#{number}", "BASE_TRANSACTION_DATE":"20200730", "ASSIGNMENT":"Assignment2",
                                    "TRANSC_CURRENCY":"-30000", "CUST_VEN_CODE2":"60000001"
                                 }]
            }]
      }.to_json
      x=Time.now
      begin
        Rails.logger.info("SAP Provision Revenue BatchID: #{number} | started at: #{x}")
        res = HttpSender.new("https://POAPIUSER:Mahindra%40123@mllhecqa.mahindralogistics.com:44302/RESTAdapter/api/RevenueRecognition_CostProvision").post_json(revenue_json)
        time_taken = Time.now - x
        doc = JSON.parse(res.body.presence || '{}').to_h.try(:[],'Record').try(:select) {|r| r.try(:[], "MESSAGE_DETAILS").try(:map) {|m| m.try(:[], "MSG_SNO")}.include?(605) }.try(:first).try(:[], "PROVISION_DOC_NUM")
        Rails.logger.info("SAP Provision Revenue BatchID: 2002#{number} | DocNo.: #{doc}   | Time: #{time_taken}")
      rescue Exception => e
        time_taken = Time.now - x
        doc = "Failed"
        Rails.logger.info("SAP Provision Revenue BatchID: #{number} | Failed at: #{time_taken} Error: #{e.message}")
      end
      file.puts("#{number} | Revenue | #{x} | #{doc} | #{time_taken}")
      #else
      cost_json = { "Record":[{ "EVENT":"PST", "SRC_SYS":"SIPX", "TRN_BATCHID": "9#{number}","CO_CODE":1022, "DOC_DATE": 20200730,
                 "POST_DATE":20200730, "HEAD_CURR":"INR", "DOC_TYPE":"ZA", 
                 "ITEM_DETAILS":[{ "GL_ID": "5000000010","INTRNL_ORDR": "40000004", "ITEM_TEXT":"Text2", "BASE_TYPE":"SHIPXLR",
                                   "BASE_TRANSACTION": "LLrXYA#{number}", "BASE_TRANSACTION_DATE":"20200730", "ASSIGNMENT":"Assignment2",
                                    "TRANSC_CURRENCY":"30000", "CUST_VEN_CODE2":"0030000114"
                                 }]
            }]
      }.to_json
      x=Time.now
      begin
        Rails.logger.info("SAP Provision Cost BatchID: 9#{number} | started at: #{x}")
        res = HttpSender.new("https://POAPIUSER:Mahindra%40123@mllhecqa.mahindralogistics.com:44302/RESTAdapter/api/RevenueRecognition_CostProvision").post_json(cost_json)
        time_taken = Time.now - x
        doc = JSON.parse(res.body.presence || '{}').to_h.try(:[],'Record').try(:select) {|r| r.try(:[], "MESSAGE_DETAILS").try(:map) {|m| m.try(:[], "MSG_SNO")}.include?(605) }.try(:first).try(:[], "PROVISION_DOC_NUM")
        Rails.logger.info("SAP Provision Cost BatchID: 2002#{number} | DocNo.: #{doc}   | Time: #{time_taken}")
      rescue Exception => e
        time_taken = Time.now - x
        doc = "Failed"
        Rails.logger.info("SAP Provision Cost BatchID: #{number} | Failed at: #{time_taken} Error: #{e.message}")
      end
      file.puts("9#{number} | Cost | #{x} | #{doc} | #{time_taken}")
      #end
    end
  end

  #first step
  def send_provision(provision_detail)
    Rails.logger.info "SAP Provision Inside send_provision in SapProvisionMaster"
    @provision_detail = provision_detail
    Rails.logger.info("Inside send_provision 93: #{@provision_detail&.inspect}")
    Rails.logger.info "SAP Provision Inside send_provision 001 : #{@provision_detail.inspect}"
    @transport_order = @provision_detail.transport_order
    #### By sandeep for Duble provision
    @to_pending_pd =  @transport_order.provision_details.where(status: [ProvisionDetail::CREATED, ProvisionDetail::IN_PROGRESS, ProvisionDetail::SUBMITTED, ProvisionDetail::CHARGE_COMPUTED, ProvisionDetail::REQUEST_FOR_REVISE])

    Rails.logger.info("Inside send_provision 96: #{@to_pending_pd&.inspect}")
    @earliest_to_pending_pd = @to_pending_pd&.first
    @earliest_to_pending_pd =  @provision_detail if @earliest_to_pending_pd.nil?
    Rails.logger.info("Inside send_provision 99 : #{@earliest_to_pending_pd&.inspect}")
    Rails.logger.info "SAP Provision Inside send_provision 002 : #{@transport_order.inspect}"
    if @transport_order&.invoice&.submitted?
      Rails.logger.info "SAP Provision Inside send_provision 003 : #{@transport_order.inspect}"
      generate_general_event("SAP Close: Invoice is Submitted")
      @provision_detail.close!
    elsif @earliest_to_pending_pd&.id != @provision_detail&.id
      Rails.logger.info("Inside send_provision 105: @earliest_to_pending_pd&.id != @provision_detail&.id ")
      generate_general_event("Close Duplicate Provision Record")
      @provision_detail.close!
    elsif @provision_detail.status.in?(ProvisionDetail::REVISE_STATUS)
      Rails.logger.info "SAP Provision Inside send_provision 004 "
      # if last_revised
      #   @provision_detail.update_attributes(status: "In_progress")
      #   send_provision(@provision_detail)
      # else
      #Rails.logger.info("SAP Attrs: #{provision_detail.status} ---- #{@provision_detail.attributes} at value: #{get_attrs(true)}")
      #if provision_detail.status == "request_for_close" 
        send_revise_provision
      #elsif get_attrs(true) == "revise"
       # send_revise_provision
      #else
        #@provision_detail.update_attributes(status: "request_for_correction")
        #send_provision(@provision_detail)
      # end
    else
      Rails.logger.info "SAP Provision Inside send_provision 005 : #{@provision_detail.inspect}"
      return unless @transport_order.edit_charge?
      Rails.logger.info "SAP Provision Inside send_provision 006"
      if @provision_detail.is_revenue?
        Rails.logger.info "SAP Provision Inside send_provision 007"
        @revenue_provision_detail = provision_detail
        Rails.logger.info "SAP Provision Inside send_provision 008 : #{@revenue_provision_detail.inspect}"
        @cost_provision_detail = provision_detail.cost_provision_detail
        Rails.logger.info "SAP Provision Inside send_provision 009 : #{@cost_provision_detail.inspect}"
      elsif @provision_detail.is_cost?
        Rails.logger.info "SAP Provision Inside send_provision 0010 "
        @cost_provision_detail = provision_detail
        Rails.logger.info "SAP Provision Inside send_provision 0011 : #{@cost_provision_detail.inspect}"
        @revenue_provision_detail = provision_detail.revenue_provision_detail
        Rails.logger.info "SAP Provision Inside send_provision 0012 : #{@revenue_provision_detail.inspect}"
      end

      if @revenue_provision_detail.present? && !@revenue_provision_detail.status.in?(ProvisionDetail::COMPLETED_STATUS)
        Rails.logger.info "SAP Provision Inside send_provision 0013 : #{@revenue_provision_detail.inspect}"
        @req_status = @revenue_provision_detail.status
        Rails.logger.info "SAP Provision Inside send_provision 0014 : #{@req_status}"
        @revenue_provision_detail.update_attribute(:status, "in_progress") unless @req_status == "request_for_correction"
        Rails.logger.info "SAP Provision Inside send_provision 0015"
        @transport_order = @revenue_provision_detail.transport_order
        Rails.logger.info "SAP Provision Inside send_provision 0016 TO : #{@transport_order.inspect}"
        @contract = @transport_order.contract
        Rails.logger.info "SAP Provision Inside send_provision 0017 : #{@contract.inspect}"
        if @contract.present?
          Rails.logger.info "SAP Provision Inside send_provision 0018 : #{@contract.inspect}"
          @provision_detail = @revenue_provision_detail
          Rails.logger.info "SAP Provision Inside send_provision 0019 1 : #{@provision_detail.inspect}---"
          Rails.logger.info "SAP Provision Inside send_provision 0019 2 : #{get_attrs.inspect}---"
          @revenue_provision_detail.update_attributes(get_attrs)
          Rails.logger.info "SAP Provision Inside send_provision 0020 #{get_attrs.inspect}"
          @revenue_provision_detail.set_provision_period_id
          Rails.logger.info "SAP Provision Inside send_provision 0021"
          @revenue_provision_detail.save
          Rails.logger.info "SAP Provision Inside send_provision 0022"
          @provision_detail = @revenue_provision_detail.reload
          Rails.logger.info "SAP Provision Inside send_provision 0019 : #{@provision_detail.inspect}"
          send_revenue_provision
        else
          Rails.logger.info "SAP Provision Inside send_provision 0020 "
          @provision_detail = @revenue_provision_detail
          generate_general_event("SAP Provision :: SAP Revenue: No Contract is defined", Event::REJECTED)
          @provision_detail.update_attributes(status: "submit_failed")
          return
          #raise ShipxException.new("SAP Revenue: No Contract is defined", @revenue_provision_detail)
        end
      end

      if @cost_provision_detail.present? && !@cost_provision_detail.status.in?(ProvisionDetail::COMPLETED_STATUS)
        @req_status = @cost_provision_detail.status
        @cost_provision_detail.update_attribute(:status, "in_progress") unless @req_status == "request_for_correction"
        @transport_order = @cost_provision_detail.transport_order
        @contract = @transport_order.contract
        if @contract.present?
          @provision_detail = @cost_provision_detail
          @cost_provision_detail.update_attributes(get_attrs)
          @cost_provision_detail.set_provision_period_id
          @cost_provision_detail.save
          @provision_detail = @cost_provision_detail.reload
          send_cost_provision
        else
          @provision_detail = @cost_provision_detail
          generate_general_event("SAP Cost: No Contract is defined", Event::REJECTED)
          @provision_detail.update_attributes(status: "submit_failed")
          return
          #raise ShipxException.new("SAP Cost: No Contract is defined", @cost_provision_detail)
        end
      end
    end
  end

  def get_changes(provision_detail)
    @provision_detail = provision_detail
    if @provision_detail.is_revenue?
      @revenue_provision_detail = provision_detail
      @cost_provision_detail = provision_detail.cost_provision_detail
      @transport_order = @revenue_provision_detail.transport_order
    else
      @cost_provision_detail = provision_detail
      @revenue_provision_detail = provision_detail.revenue_provision_detail
      @transport_order = @cost_provision_detail.transport_order
    end
    get_attrs
  end

  def update_csv_file(request_json, _doc_no, time_taken)
    Rails.logger.info("SAP Writing To File #{Time.now}")
    CSV.open("/tmp/#{Date.today}TestCase.csv", "a+") do |csv| 
      if csv.count == 0
        csv << ["ProvisionId", "EVENT", "SRC_SYS", "TRN_BATCHID", "CO_CODE", "DOC_DATE", "POST_DATE", 
          "HEAD_CURR", "HEAD_TEXT", "DOC_TYPE", "GL_ID", "ITEM_TEXT", "INTRNL_ORDR", "BASE_TYPE", "BASE_TRANSACTION", "BASE_TRANSACTION_DATE", 
          "ASSIGNMENT", "TRANSC_CURRENCY", "CUST_VEN_CODE2", "REFERENCE", "CreatedOn", "DOC_TO_REVERSE_FY", "ProcessedOn", "DOC_TO_REVERSE_NO", "PROVISION_DOC_NUM", "Time Taken (MM:SS)"]
        
      end
      request_hash = JSON.parse(request_json).try(:[], "Record").try(:first)
      if request_hash.try(:[], "ITEM_DETAILS").present?
        request_hash.try(:[], "ITEM_DETAILS").each do |cl|
          csv << [
            @provision_detail.id, "PST", "SIPX", @provision_detail.ref3, "1022", provision_date, provision_date,
            "INR", "", doc_type, cl["GL_ID"], "", cl["INTRNL_ORDR"], cl["BASE_TYPE"], cl["BASE_TRANSACTION"], 
            cl["BASE_TRANSACTION_DATE"], "", cl["TRANSC_CURRENCY"], cl["CUST_VEN_CODE2"], request_hash.try(:[], "REFERENCE"), @provision_detail.created_at, 
            "", Time.now, "", _doc_no, time_taken
          ]
        end
      else
        csv << [
          @provision_detail.id, "REV", "SIPX", @provision_detail.ref3, "1022", provision_date, provision_date,
          "INR", "", doc_type, "", "", "", "", "", "", "", "", "", 
          request_hash.try(:[], "REFERENCE"), @provision_detail.created_at, 
          request_hash.try(:[], "DOC_TO_REVERSE_FY"), Time.now, request_hash.try(:[], "DOC_TO_REVERSE_NO"), _doc_no, time_taken
        ]
      end
    end
  end

  def get_attrs(validate=false)
    is_a_cost = @provision_detail.is_cost?
    attrs = {}
    if is_a_cost && @revenue_provision_detail.present?
       @revenue_provision_detail.reload
      transport_order_number = @revenue_provision_detail.try(:transport_order_number)
      _transaction_date = @revenue_provision_detail.try(:transaction_date)
      provision_date = @revenue_provision_detail.try(:provision_date).presence || @provision_detail.try(:provision_date)
      provision_date = Time.now if (provision_date.month != Date.today.month) && ((provision_date.end_of_month + 2.days).month != Date.today.month)
      internal_order_id = @revenue_provision_detail.try(:internal_order_id)
      contract_id = @provision_detail.transport_order.try(:contract_id)
      facility_id = @provision_detail.transport_order.try(:contract).try(:invoice_from_id)
    elsif @transport_order.is_a?(Lr)
      Rails.logger.info "Logger 1  transport_order-> Provision: get_attrs: #{@transport_order.inspect}"
      transport_order_number = @transport_order.number
      Rails.logger.info "Logger 2 -> Provision: get_attrs: #{transport_order_number.inspect}"
      _transaction_date = transaction_date.presence || @transport_order.original_eta
      Rails.logger.info "Logger 3 -> Provision: get_attrs: #{_transaction_date.inspect}"
      provision_date = get_provision_date([@transport_order.dispatch_date, @transport_order.dispatch_event_created_at], [@transport_order.delivered_at, @transport_order.delivery_event_recorded_at])
      Rails.logger.info "Logger 4 -> Provision: get_attrs: #{provision_date.inspect}"
      contract_id = @transport_order.try(:contract_id)
      Rails.logger.info "Logger 5 -> Provision: get_attrs: #{contract_id.inspect}"
      if @transport_order.try(:contract)&.original_shipper_group_id.present? && @transport_order.try(:contract)&.group_data.present?
        Rails.logger.info "Logger 5 if -> Provision: for the company group level: #{contract_id.inspect}"
        internal_order_id = fetch_io_for_company_group_shipper(@transport_order)
      else
        Rails.logger.info "Logger 5 else -> Provision: for the default: #{contract_id.inspect}"
        internal_order_id = @transport_order.try(:contract).try(:internal_order_id)
      end
      Rails.logger.info "Logger 6 -> Provision: get_attrs: #{internal_order_id.inspect}"
      facility_id = @transport_order.try(:contract).try(:invoice_to_id)
    elsif @transport_order.is_a?(TripOrder)
      Rails.logger.info "Logger 7 TripOrder -> Provision: get_attrs: #{@transport_order.inspect}"
      dispatch_created = @transport_order.manifest.dispatch_event.try(:created_at)
      delivery_created = @transport_order.manifest.challan.events.detect { |e| e.event_type == Event::DELIVERED }.try(:created_at)
      transport_order_number = @transport_order.transport_order_reference
      _transaction_date = transaction_date
      provision_date = get_provision_date([@transport_order.dispatch_date, dispatch_created], [@transport_order.delivered_at, delivery_created])
      contract_id = @transport_order.try(:contract_id)
      internal_order_id = @transport_order.try(:contract).try(:internal_order_id)
      facility_id = @transport_order.try(:contract).try(:invoice_to_id)
    elsif @transport_order.is_a?(AttachedVehicleOrder)
      Rails.logger.info "Logger 8 AttachedVehicleOrder -> Provision: get_attrs: #{@transport_order.inspect}"
      transport_order_number = @transport_order.transport_order_reference
      _transaction_date = transaction_date
      provision_date = get_provision_date([@transport_order.dispatch_date, nil], [@transport_order.delivered_at, Date.today])
      contract_id = @transport_order.try(:contract_id)
      facility_id = @transport_order.try(:contract).try(:invoice_to_id)
      if @transport_order.shipper_id != 6600
        internal_order_id = @transport_order.try(:contract).try(:internal_order_id)
      end
    elsif @transport_order.is_a?(Challan)
      Rails.logger.info "Logger 9 Challan -> Provision: get_attrs: #{@transport_order.inspect}"
      dispatch_created = @transport_order.events.detect { |e| e.event_type == Event::DISPATCHED }.try(:created_at)
      delivery_created = @transport_order.events.detect { |e| e.event_type == Event::DELIVERED }.try(:created_at)
      transport_order_number = @transport_order.requestable_for_billing.try(:number)
      _transaction_date = transaction_date
      provision_date = get_provision_date([@transport_order.dispatch_date, dispatch_created], [@transport_order.delivered_at, delivery_created])
      contract_id = @transport_order.try(:contract_id)
      if @transport_order.requestable_for_billing.is_a?(Manifest)
        facility_id = case
          when @transport_order.is_pickup_trip then @transport_order.requestable_for_billing&.final_destination_facility&.id
          when @transport_order.is_line_haul_trip || @transport_order.is_feeder_trip then @transport_order.requestable_for_billing&.origin_facility&.id
          else nil
        end
      end
      facility_id ||= @transport_order.try(:contract).try(:invoice_from_id)
    end

    if validate
      return "revise" if (transport_order_number != @provision_detail.transport_order_number) ||
                         (_transaction_date != @provision_detail.transaction_date) ||
                         (provision_date != @provision_detail.provision_date)
      return "correction"
    end

    if is_a_cost
      if (@transport_order.shipper_id == 6600 && @revenue_provision_detail.present?)
        cost_tr = @revenue_provision_detail.transport_order&.outsourced_lr.presence || @revenue_provision_detail.transport_order&.secondary_transport_order.presence || @revenue_provision_detail.transport_order
        charges = cost_tr&.cost_contributers.where(is_delivery: true)&.last&.cost_charges
        internal_order_id = nil
        facility_id = @revenue_provision_detail.transport_order.outsourced_lr.try(:serving_facility_at_destination_id)
      elsif @revenue_provision_detail.present? && @revenue_provision_detail.transport_order.cost_contributers.present?
        # charges = @revenue_provision_detail.transport_order.cost_contributers.map(&:cost_charges).inject{|memo, el| memo.merge( el ){|k, old_v, new_v| old_v + new_v}}.except("service_tax", "igst_tax", "cgst_tax", "sgst_tax","ugst_tax")
        charges = @transport_order.charges.except("service_tax", "igst_tax", "cgst_tax", "sgst_tax","ugst_tax")
      else
        charges = @transport_order.charges.except("service_tax", "igst_tax", "cgst_tax", "sgst_tax","ugst_tax")
      end
      attrs[:ref3] = "SI" + @provision_detail.ref1.to_s + Time.now.strftime('%Y%m%d') + @provision_detail.id.to_s.rjust(7, '0') if @provision_detail.ref3.blank? || @req_status == "request_for_correction"
    else
      charges = @transport_order.charges.except("service_tax", "igst_tax", "cgst_tax", "sgst_tax","ugst_tax")
      attrs[:ref3] = "SI" + @provision_detail.ref1.to_s + Time.now.strftime('%Y%m%d') + @provision_detail.id.to_s.rjust(7, '0') if @provision_detail.ref3.blank? || @req_status == "request_for_correction"
    end
    if @provision_detail.charges.sum(&:last) != charges.sum(&:last)
      attrs[:charges] = charges
      attrs[:status] = "charge_computed"
    end
    provision_date = @provision_detail.provision_date.presence || Time.now if provision_date.blank?
    unless provision_date.month == Time.now.month
      if (provision_date.to_datetime.end_of_month + 2.days).end_of_day <= Time.now
        provision_date = Time.now
      elsif (provision_date.to_datetime.end_of_month + 2.days).end_of_day >= Time.now
        provision_date = provision_date.to_datetime.end_of_month.beginning_of_day
      end
    end

    if @provision_detail.ref1.in?([SapProvision::Create::RR_TYPE2_DT, SapProvision::Create::CP_TYPE2_DT])
      period = mll.provision_periods.where('? BETWEEN start_date AND end_date', 1.month.ago).sort_by(&:start_date)&.first
      provision_date = period&.end_date 
      attrs[:provision_period_id] = period&.id
      if @revenue_provision_detail.present?
        _transaction_date = @revenue_provision_detail.transaction_date
      else
        _transaction_date = @transport_order.is_a?(Lr) ? @transport_order&.original_eta : (@transport_order&.original_eta.presence || @transport_order&.manifest&.challan&.original_eta)
      end
    end
    _transaction_date = transaction_date.presence || @transport_order.original_eta if _transaction_date.blank?
    internal_order_number = internal_order_id.present? ? InternalOrder.find_by_id(internal_order_id).try(:number) : facility_id.present? && Facility.find_by_id(facility_id).try(:facility_ref1)
    attrs[:transport_order_number] = transport_order_number if @provision_detail.transport_order_number != transport_order_number
    attrs[:transaction_date] = _transaction_date if @provision_detail.transaction_date != _transaction_date
    attrs[:provision_date] = provision_date if @provision_detail.provision_date != provision_date
    #attrs[:provision_date]  = @provision_detail.transport_order.delivered_at if @provision_detail.transport_order.try(:shipx_customer_id) == 485033 && @provision_detail.transport_order.delivered_at.present?
    attrs[:internal_order_id] = internal_order_id if @provision_detail.internal_order_id != internal_order_id
    Rails.logger.info "Logger 10 attrs creation -> Provision: get_attrs:---#{@transport_order.inspect}-- #{attrs.inspect}"
    attrs[:contract_id] = contract_id if @provision_detail.contract_id != contract_id
    attrs[:facility_id] = facility_id if @provision_detail.facility_id != facility_id
    attrs[:internal_order_number] = internal_order_number if @provision_detail.internal_order_number.to_s != internal_order_number
    Rails.logger.info "Logger 11 attrs end -> Provision: get_attrs: --#{@transport_order.inspect}---#{attrs.inspect}"
    attrs
  end

  def get_provision_date(dispatch_dates, delivery_dates)
    return nil if @transport_order.contract.blank?
    if @transport_order.contract.try(:when_to_provision) == Contract::WHEN_TO_PROVISION_OPTION_DISPATCHED
      compare_and_get_date(dispatch_dates.first, dispatch_dates.last)
    elsif @transport_order.contract.try(:when_to_provision) == Contract::WHEN_TO_PROVISION_OPTION_DELIVERED
      transaction_date.blank? ? compare_and_get_date(@transport_order.original_eta, Date.today.beginning_of_day) : compare_and_get_date(delivery_dates.first, delivery_dates.last)
    end
  end

  def compare_and_get_date(occurred_at, created_at)
    return occurred_at if created_at.blank?
    if occurred_at.month == created_at.month && created_at.to_date.between?(Date.today.beginning_of_month, Date.today.end_of_month)
      created_at
    else
      pp = mll.provision_periods.where("? BETWEEN start_date AND end_date", occurred_at).last
      #pp = mll.provision_periods.where("? BETWEEN start_date AND end_date", created_at).last if pp.blank?
      pp.try(:active?) ? occurred_at.end_of_month : [Date.today.beginning_of_day, created_at.try(:to_datetime)].compact.max
    end
  end

  def transaction_date
    @transaction_date ||= @transport_order.get_provision_transaction_date
  end 

  def notify_users(state, json, response_hash)
    #content = ["MLL-Prod - Transport Order Number: #{ @provision_detail.transport_order_number}"]
    #content <<  "#{state} Request: <br/> #{JSON.pretty_generate(JSON.parse(json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    #content << "<br/> Response: <br/> #{JSON.pretty_generate(response_hash, {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    #NotificationMailer.send_later_with_options({queue: 'provision'}, :mail_with_attachments, Company.find(2), ["OMBASE.BHAGWAT@mahindra.com"], "SAP Provision MLL-Prod- Request & Response", content.join('<br/>'), [])
  end

  def send_revise_provision
    res = ""
    begin
      #@provision_detail.update_attributes(status: "revise_failed")
      #generate_general_event("Stopped till 3rd Apr", Event::REJECTED)
      #return
      Rails.logger.info("SAP Revsie Request: #{revise_json}")
      a = Time.now
      res = HttpSender.new(reverse_url).post_json(revise_json)
      b = Time.at(Time.now - a).utc.strftime "%M:%S"
      response_hash = JSON.parse(res.body.presence || "{}").to_h
      #notify_users("PROVISION REV", revise_json, response_hash)
      # doc_no = response_hash.try(:[],"Record").try(:first).try(:[], "REVERSAL_DOC_NO").presence || ""
      success_message = response_hash["Record"].find { |r| r["MSG_TYP"] == "S" }
      if success_message.present?
        doc_no = success_message["REVERSAL_DOC_NO"].presence || ""
      else
        error_message = response_hash["Record"].find { |r| r["MSG_TYP"] == "E" }
        message = error_message["MESSAGE"]
        doc_no = message&.match(/Document (.*?)\/.*already/).try(:[], 1)
      end
      odn_no = response_hash.try(:[],"Record").try(:first).try(:[], "REVERSAL_DOC_ODN").presence || ""
      Rails.logger.info("SAP Revise Response: #{response_hash}")
      if doc_no.to_i.zero?
        message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS")&.detect{|msg| msg["MSG_SNO"] == 0}.try(:[], "MESSAGE")
        doc_no = message&.match(/Document (.*?)\/.*already/).try(:[], 1)
      end
      generate_general_event("SAP -> Received REVERSAL_DOC_ODN : #{odn_no} and DOC_NUM: #{doc_no}") if response_hash.present? && !doc_no.to_i.zero?
      update_csv_file(revise_json, doc_no, b)
      #raise ShipxException.new("code: #{res.code} body: #{res.body}", @provision_detail) 
      if doc_no.to_i.zero?
        generate_general_event("SAP Response -> #{response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE")}", Event::REJECTED)
        @provision_detail.update_attributes(status: "revise_failed")
        notify_users("PROVISION REV", revise_json, response_hash)
        return
      end
      status = @provision_detail.status == "request_for_revise" ? "revised" : "closed"
      @provision_detail.update_attributes(ref5: doc_no, status: status)
      if status == "revised"
	generate_general_event("Revised without new Provision", Event::REJECTED)
        create_a_new_provision  # will be activated after Apr 3rd
        #(@provision_detail.is_a?(RevenueProvisionDetail) ? @provision_detail : (@provision_detail.revenue_provision_detail.presence || @provision_detail)).transport_order.generate_provision_offline
        #@provision_detail.transport_order.generate_provision_offline
      end
    rescue Exception => e
      Rails.logger.info("SAP Revise Failed : #{e} At: #{Time.now}")
      notify_users("PROVISION REV", revise_json, res)
      raise ShipxException.new("SAP Revise: Unable to send Revise data #{e.to_s}", @provision_detail)
    end
  end

  def create_a_new_provision
    if @provision_detail.is_a?(RevenueProvisionDetail)
      @provision_detail.transport_order.manage_provision_offline
    elsif @provision_detail.revenue_provision_detail.present?
     # sap = SapProvision.new
     # sap.transport_order = @provision_detail.revenue_provision_detail.transport_order
     # #sap.create_both_provision({ref2: @provision_detail.ref2})
     # cost_transport_order = sap.cost_transport_order
      cost_transport_order = SapProvision.get_cost_transport_order_for(@provision_detail.revenue_provision_detail.transport_order)
      attrs = {ref2: @provision_detail.ref2, ref1: @provision_detail.ref1, transport_order_id: cost_transport_order.id, status: ProvisionDetail::CREATED}
      return unless cost_transport_order.edit_charge?
      active_cost = CostProvisionDetail.create(attrs)
      active_cost.linked_detail_id = @provision_detail.linked_detail_id
      active_cost.save
      @provision_detail.revenue_provision_detail.update_attributes(linked_detail_id: active_cost.id)
      if SidekiqWorker.is_worker_active?(ProvisionDetailPostDataWorker)
        Rails.logger.info("SapProvisionMaster---create_a_new_provision---ProvisionDetailPostDataWorker--- in create new provision")
        ProvisionDetailPostDataWorker.set(queue: 'provisionpost').perform_in(2.minutes, active_cost.id, active_cost.class.name)     
      else
        Rails.logger.info("SapProvisionMaster---create_a_new_provision---DelayedJob---")
        active_cost.send_later_with_options({ queue: 'provisionpost', run_at: 2.minutes.since }, :post_data)
      end
    else
      @provision_detail.transport_order.manage_provision_offline
    end
  end

  def send_revenue_provision
    Rails.logger.info "SAP Provision :: send_revenue_provision "
    #if @provision_detail.provision_date.month != Time.now.month && (@provision_detail.provision_date.to_datetime.end_of_month + 3.days).end_of_day < Time.now
     # @provision_detail.update_attributes(status: "closed")
     # generate_general_event("SAP-Revenue Failed - Provision Period closed", Event::REJECTED)
     # return
    #end 
    res = ""
    begin
      # stopped till Apr 3rd
      #status = doc_type == "ZF" ? "eta_failed" : "submit_failed"
      #@provision_detail.update_attributes(status: status)
      #generate_general_event("Stopped Till Apr 3rd", Event::REJECTED)
      #return
      #
      Rails.logger.info("SAP Provision :: SAP Revenue Request: #{revenue_json}")
      a = Time.now
      res = HttpSender.new(provision_url).post_json(revenue_json)
      Rails.logger.info "SAP Provision sap provision : #{res}"
      b = Time.at(Time.now - a).utc.strftime "%M:%S"
      response_hash = JSON.parse(res.body.presence || "{}").to_h
      #notify_users("REVENUE PST", revenue_json, response_hash)
      doc_no = response_hash.try(:[],"Record").try(:first).try(:[], "PROVISION_DOC_NUM").presence || ""
      actual_record = response_hash.try(:[],"Record").try(:select) {|r| r.try(:[], "MESSAGE_DETAILS").try(:map) {|m| m.try(:[], "MSG_SNO")}.include?(605) }.try(:first)
      doc_no = actual_record.try(:[], "PROVISION_DOC_NUM").presence || doc_no if doc_type == "ZF"
      fisc_year = actual_record.try(:[], "FISC_YEAR").presence || ""
      Rails.logger.info("SAP Provision :: SAP Revenue Response: #{response_hash}")
      if doc_no.to_i.zero?
        message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS")&.detect{|msg| msg["MSG_SNO"] == 0}.try(:[], "MESSAGE")
        doc_no = message&.match(/Document (.*?)\/.*already/).try(:[], 1)
        fisc_year = message&.match(/Document .*?\/.*?\/(\d{4}) already/)&.captures&.first
      end
      generate_general_event("SAP Provision :: SAP -> Received DOC_NUM: #{doc_no}") if response_hash.present? && !doc_no.to_i.zero?
      update_csv_file(revenue_json, doc_no, b)
      #raise ShipxException.new("code: #{res.code} body: #{res.body}", @provision_detail) 
      if doc_no.to_i.zero?
        generate_general_event("SAP Provision :: SAP Response -> #{response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").try(:map) {|m| m["MESSAGE"]}.try(:join)}", Event::REJECTED)
        status = doc_type == "ZF" ? "eta_failed" : "submit_failed"
        @provision_detail.update_attributes(status: status)
        notify_users("REVENUE PST", revenue_json, response_hash)
        return
      end
      status = doc_type == "ZF" ? "eta_submitted" : "submitted"
      Rails.logger.info "SAP Provision :: #{status}"
      @provision_detail.update_attributes(ref4: doc_no, ref6: fisc_year, status: status)
      #@provision_detail.transport_order.revenue_provision_details.where('status not in (?)', ProvisionDetail::COMPLETED_STATUS).update_all(status: ProvisionDetail::CANCELLED)
    rescue Exception => e
      Rails.logger.info("SAP Provision :: SAP Revenue Failed : #{e.message}")
      notify_users("REVENUE PST", revenue_json, res)
      @provision_detail.update_attributes(status: "request_for_correction") if @req_status == "request_for_correction"
      raise ShipxException.new("SAP Revenue: Unable to send revenue data. #{e.to_s} At: #{Time.now}", @provision_detail)
    end
  end

  def send_cost_provision
    #if @provision_detail.provision_date.month != Time.now.month && (@provision_detail.provision_date.to_datetime.end_of_month + 3.days).end_of_day < Time.now
     # @provision_detail.update_attributes(status: "closed")
     # generate_general_event("SAP-Revenue Failed - Provision Period closed", Event::REJECTED)
     # return
    #end
    #stopped till 3rd Apr
    #status = doc_type == "ZE" ? "eta_failed" : "submit_failed"
    #@provision_detail.update_attributes(status: status)
    #generate_general_event("Stopped Till Apr 3rd", Event::REJECTED)
    #return
    # 
    if @revenue_provision_detail.present? && !@revenue_provision_detail.status.in?(ProvisionDetail::COMPLETED_STATUS)
      @provision_detail.update_attributes(status: "revenue_pending")
      generate_general_event("SAP -> Revenue Submission Pending", Event::REJECTED)
      return
    end 
   # if @revenue_provision_detail.present? && !@revenue_provision_detail.status.in?(ProvisionDetail::COMPLETED_STATUS)
   #    generate_general_event("SAP -> Revenue Submission Pending", Event::REJECTED)
   #    return
   # end
    res = ""
    begin
      Rails.logger.info("SAP Cost Request: #{cost_json}")
      a = Time.now
      res = HttpSender.new(provision_url).post_json(cost_json)
      b = Time.at(Time.now - a).utc.strftime "%M:%S"
      response_hash = JSON.parse(res.body.presence || "{}").to_h
      #notify_users("COST PST", cost_json, response_hash)
      doc_no = response_hash.try(:[],"Record").try(:first).try(:[], "PROVISION_DOC_NUM").presence || ""
      actual_record = response_hash.try(:[],"Record").try(:select) {|r| r.try(:[], "MESSAGE_DETAILS").try(:map) {|m| m.try(:[], "MSG_SNO")}.include?(605) }.try(:first)
      doc_no = actual_record.try(:[], "PROVISION_DOC_NUM").presence || doc_no if doc_type == "ZE"
      fisc_year = actual_record.try(:[], "FISC_YEAR").presence || ""
      #odn_no = response_hash.try(:[],"Record").try(:first).try(:[], "ODN_NUM").presence || ""
      Rails.logger.info("SAP Cost Response: #{response_hash}")
      if doc_no.to_i.zero?
        message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS")&.detect{|msg| msg["MSG_SNO"] == 0}.try(:[], "MESSAGE")
        doc_no = message&.match(/Document (.*?)\/.*already/).try(:[], 1)
      end
      generate_general_event("SAP -> Received DOC_NUM: #{doc_no}") if response_hash.present? && !doc_no.to_i.zero?
      update_csv_file(cost_json, doc_no, b)
      #raise ShipxException.new("code: #{res.code} body: #{res.body}", @provision_detail) if doc_no.to_i.zero?
      if doc_no.to_i.zero?
        generate_general_event("SAP Response -> #{response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").try(:map) {|m| m["MESSAGE"]}.try(:join)}", Event::REJECTED)
        status = doc_type == "ZE" ? "eta_failed" : "submit_failed"
        @provision_detail.update_attributes(status: status)
        notify_users("COST PST", cost_json, response_hash)
        return 
      end
      status = doc_type == "ZE" ? "eta_submitted" : "submitted"
      @provision_detail.update_attributes(ref4: doc_no, ref6: fisc_year, status: status)
      #@provision_detail.transport_order.cost_provision_details.where('status not in (?)', ProvisionDetail::COMPLETED_STATUS).update_all(status: ProvisionDetail::CANCELLED)
    rescue Exception => e
      Rails.logger.info("SAP Cost Failed : #{e.message} At : #{Time.now}")
      notify_users("COST PST", cost_json, res)
      @provision_detail.update_attributes(status: "request_for_correction") if @req_status == "request_for_correction"
      raise ShipxException.new("SAP Cost: Unable to send cost data. #{e.to_s}", @provision_detail)
    end
  end

  def revise_json
    { Record: 
      [{ 
        EVENT: "REV", SRC_SYS: "SIPX", CO_CODE: "1022", REV_REASON: rev_reason,
        DOC_TO_REVERSE_NO: doc_number, REFERENCE: '', DOC_TO_REVERSE_FY: doc_date, POST_DATE: current_date
      }]
    }.to_json
  end

  def current_date
    if @provision_detail.provision_date.month == Time.now.month || (@provision_detail.provision_date.to_datetime.end_of_month + 2.days).end_of_day <= Time.now
      date = Time.now.try(:strftime, '%Y%m%d')
    elsif (@provision_detail.provision_date.to_datetime.end_of_month + 2.days).end_of_day >= Time.now
      date = @provision_detail.provision_date.to_datetime.end_of_month.try(:strftime, '%Y%m%d')
    else
      date = Time.now.try(:strftime, '%Y%m%d')
    end 
    #(compare_and_get_date(@provision_detail.provision_date, Time.now).presence || Time.now).try(:strftime, '%Y%m%d')
    #Time.now.try(:strftime, '%Y%m%d')
    date.presence || Time.now.try(:strftime, '%Y%m%d')
  end

  def rev_reason
    current_date.to_datetime.month == Time.now.month ? "01" : "02"
  end

  def doc_number
    @provision_detail.ref4
  end

  def doc_date
    @provision_detail.ref6.presence || Time.now.year.to_s
  end

  def last_revised
    @transport_order&.invoice&.events&.reverse_order&.detect{|l| l.event_type.in?([Event::SUBMITTED, Event::REVISE])}&.event_type == Event::REVISE
  end

  def generate_general_event(message = "", event_type = Event::GENERAL)
    @provision_detail.generate_provision_detail_event!({event_type: event_type, creator_id: user&.id, reported_by: user.try(:name), description: message})
  end
 
  def revenue_lr_level_hash
    #internal_order.try(:number)
    @revenue_lr_level_hash ||= { INTRNL_ORDR: internal_order_number, BASE_TYPE: transport_order_type, BASE_TRANSACTION: transport_order_number, BASE_TRANSACTION_DATE: tr_transaction_date,
           CUST_VEN_CODE2: invoice_to_code, ASSIGNMENT: "", ITEM_TEXT: ""
    }
  end

  def cost_lr_level_hash
    @cost_lr_level_hash ||= { INTRNL_ORDR: internal_order_number, BASE_TYPE: transport_order_type, BASE_TRANSACTION: transport_order_number, BASE_TRANSACTION_DATE: tr_transaction_date,
           ASSIGNMENT: "", ITEM_TEXT: ""
    }
  end

  def header_hash
    { EVENT: event, SRC_SYS: "SIPX", CO_CODE: "1022", HEAD_CURR: "INR", DOC_DATE: provision_date, POST_DATE: provision_date}
  end

  def event
    Rails.logger.info("SAP STATUS : #{@req_status}")
    @req_status == "request_for_correction" ? "COR" : "PST"
  end

  def internal_order_number
    @provision_detail&.internal_order_number.presence || @provision_detail&.internal_order&.number.presence || @provision_detail&.facility&.facility_ref1.presence || ""
    #@internal_order_number ||= internal_order.try(:number).presence || ""
  end

  def internal_order
    @contract.internal_order.presence || @revenue_provision_detail.try(:contract).try(:internal_order)
  end

  def internal_company?
    internal_order&.group == "Y" ? true : false
  end

  def transport_order_type
    @provision_detail.ref2
    #SHIPXLR"
  end

  def invoice_to_code
    #"60000001"
    invoice_to.try(:code)
  end

  def invoice_from_code
    #"30000089"
    invoice_from.try(:code)
  end

  # this is the old code
  def invoice_to_old
    @contract&.invoice_to.presence || @contract&.customer&.primary_facility
  end

  # this is the new code for getting the invoice to facility from the company group data.
  def invoice_to
    Rails.logger.info "Logger 1 >> for the invoice to #{@transport_order.inspect}"
    if @contract&.original_shipper_group_id.present? && @contract&.group_data.present?
      Rails.logger.info "Logger 2 >> for the invoice to #{@transport_order.inspect}"
      group_data = @contract&.group_data
      shipper_id = @transport_order&.shipper_id
      group_data_json = JSON.parse(group_data)
      matching_row = group_data_json.values.find { |row| row["rowId"] == "row-#{shipper_id}" }
      matching_row = group_data_json.values.find { |row| row["rowId"].include?("row-#{lr.shipper_id}-") } if matching_row.nil?
      invoice_to_id = matching_row["invoiceOrderTo"]
      invoice_to_facility_id = Facility.find_by(id: invoice_to_id)
      Rails.logger.info "Logger 3 >> for the invoice to #{invoice_to_facility_id.inspect}"
      invoice_to_facility_id
    else
      @contract&.invoice_to.presence || @contract&.customer&.primary_facility
    end
  end

  def invoice_from
    @contract&.invoice_from.presence || @contract&.vendor&.primary_facility
  end

  def transport_order_number
    @provision_detail.transport_order_number
  end

  def tr_transaction_date
    @provision_detail.transaction_date.try(:strftime, '%Y%m%d')
  end

  def provision_date
    @provision_detail.provision_date.try(:strftime, '%Y%m%d')
    #(Time.now - 4.month).try(:strftime, '%Y%m%d')
  end

  def batch_id
    @provision_detail.ref3
  end

  def doc_type
    @provision_detail.ref1
  end

  def revenue_json
    revenue_json = { Record: [ header_hash.merge({DOC_TYPE: doc_type, TRN_BATCHID: batch_id, ITEM_DETAILS: revenue_line_items}) ] }
    revenue_json.to_json
  end

  def cost_json
    cost_json = { Record: [ header_hash.merge({DOC_TYPE: doc_type, TRN_BATCHID: batch_id, ITEM_DETAILS: cost_line_items}) ]}
    cost_json.to_json
  end

  def revenue_charges
    @revenue_charges ||= @revenue_provision_detail.charges
  end

  def cost_charges
    @cost_charges ||= @cost_provision_detail.charges
  end

  def revenue_line_items
    line_items = []
    lr_level_json = revenue_lr_level_hash.merge({CUST_VEN_CODE2: invoice_to_code})
    selected_charge_types = ["service_tax", "igst_tax", "cgst_tax", "sgst_tax","ugst_tax"]
    revenue_gl_codes.group_by(&:name).each do |name, gls|
      next if gls.count == 1 && gls.first.reference_1 == "Other Charges"
      charge = 0
      revenue_charges.each do |k,v|
        if gls.map(&:reference_1).include?(k.titleize)
          selected_charge_types << k
          charge += v
        end
      end
      line_items << lr_level_json.merge(revenue_charge_level_json(name, charge)) if charge.to_f != 0 || gls.first.reference_1 == "Freight Charge"
    end
    other_charge = revenue_charges.sum { |k, v| selected_charge_types.include?(k) ? 0 : v }
    line_items << lr_level_json.merge(revenue_charge_level_json(revenue_other_charge_gl_code, other_charge)) if other_charge.to_f != 0
    line_items.flatten
  end

  def revenue_charge_level_json(id, charge)
    { GL_ID: id, TRANSC_CURRENCY: charge.to_i >= 0 ? ("-" + charge.try(:to_s)) : charge.to_f.abs}
  end

  def revenue_gl_codes
    return @revenue_gl_codes if @revenue_gl_codes.present?
    if internal_company?
      @revenue_gl_codes ||= CategoryCode.where(category: "MLL-SAP-Revenue General Ledger", reference_2: "Y")
    else
      @revenue_gl_codes ||= CategoryCode.where(category: "MLL-SAP-Revenue General Ledger", reference_2: "N")
    end
    @revenue_gl_codes
  end

  def revenue_other_charge_gl_code
    @revenue_other_charge_gl_code ||= revenue_gl_codes.where(reference_1: "Other Charges").last.try(:name)
  end

  def cost_line_items
    line_items = []
    lr_level_hash = cost_lr_level_hash.merge({CUST_VEN_CODE2: invoice_from_code})
    selected_charge_types = ["service_tax", "igst_tax", "cgst_tax", "sgst_tax", "ugst_tax"]
    cost_gl_codes.group_by(&:name).each do |name, gls|
      next if gls.count == 1 && gls.first.reference_1 == "Other Charges"
      charge = 0
      cost_charges.each do |k,v|
        if gls.map{|l| l.reference_1.downcase.underscorize}.include?(k)
          selected_charge_types << k
          charge += v
        end
      end
      line_items << lr_level_hash.merge(cost_charge_level_json(name, charge)) if charge.to_f != 0 || gls.first.reference_1 == "Freight Charge"
    end
    other_charge = cost_charges.sum { |k, v| selected_charge_types.include?(k) ? 0 : v }
    line_items << lr_level_hash.merge(cost_charge_level_json(cost_other_charge_gl_code, other_charge)) if other_charge.to_f != 0
    line_items.flatten
  end

  def cost_charge_level_json(id, charge)
    { GL_ID: id, TRANSC_CURRENCY: charge.try(:to_s)}
  end

  def cost_gl_codes
    @cost_gl_codes ||= CategoryCode.where(category: "MLL-SAP-Cost General Ledger")
  end

  def cost_other_charge_gl_code
    @cost_other_charge_gl_code ||= cost_gl_codes.where(reference_1: "Other Charges").last.try(:name)
  end

  def fetch_io_for_company_group_shipper(transport_order)
    contract = transport_order&.contract
    group_data = contract&.group_data
    shipper_id = transport_order&.shipper&.id
    group_data_json = JSON.parse(group_data)
    Rails.logger.info "Logger 5 fetch_io_for_company_group_shipper submethod -> Provision: for the company group level: #{contract.inspect}---#{group_data.inspect}---#{shipper_id.inspect}"
    matching_row = group_data_json.values.find { |row| row["rowId"] == "row-#{shipper_id}" }
   #this is error 
    # internal_order = matching_row["internalOrder"]
    # internal_order_id = InternalOrder.find(internal_order)&.id
    # handle nil value
    matching_row = group_data_json.values.find { |row| row["rowId"].include?("row-#{lr.shipper_id}-") } if matching_row.nil?
    if matching_row.present? && matching_row["internalOrder"].present?
      internal_order_id = InternalOrder.find_by(id: matching_row["internalOrder"])&.id
    else
      internal_order_id = nil
    end
    Rails.logger.info "Logger 5 fetch_io_for_company_group_shipper submethod -> Provision: for the company group level: #{internal_order_id.inspect}----#{matching_row.inspect}"
    return internal_order_id
  end

end
