require 'http_sender'
class SapInvoiceMaster
  attr_accessor :invoice, :sap_params, :user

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

  def customer_invoice_url
    @customer_invoice_url ||= sap_params[:customer_invoice_url]
    Rails.logger.warn("SAP | No URL specified for Customer Invoice") unless @customer_invoice_url.present?
    @customer_invoice_url.presence || ""
  end

  def customer_revise_invoice_url
    @customer_revise_invoice_url ||= sap_params[:revise_url]
    Rails.logger.warn("SAP | No URL specified for Customer Revise Invoice") unless @customer_revise_invoice_url.present?
    @customer_revise_invoice_url.presence || ""
  end

  def update_gst_charges(response_hash)
    Rails.logger.info("*************** SAP Customer Invoice Response for CSV #{response_hash}")
    response_hash.try(:[], "Record").try(:map) {|r| r.try(:[], "MESSAGE_DETAILS")}.flatten.try(:group_by) {|m| m.try(:[], "BASE_TRANSACTION")}.try(:each) do |number, list|
      Rails.logger.info("*************** SAP : #{list}, num: #{number}")
      tr = @transport_orders.find_by_number(number)
      tr = @transport_orders.detect{|t| t.transport_order_reference == number } if tr.blank?
      next if tr.blank?
      tr_igst = tr.charge_line_items.find_by_description("igst_tax")
      if tr_igst.present?
        igst = list.try(:select) {|l| l.try(:[], "TAX_TYPE") == "IGST"}.try(:sum) {|t| t.try(:[], "TAX_AMT").try(:to_f)}
        if tr_igst.total_charge.to_f != igst
          Rails.logger.info("********** SAP Customer Invoice Updating IGST: #{tr_igst.total_charge.to_f} To #{igst}")
          # tr_igst.update_attributes(total_charge: igst)
        end
      else
        tr_cgst = tr.charge_line_items.find_by_description("cgst_tax")
        Rails.logger.info("******** SAP tr_cgst : #{tr_cgst.inspect} ")
        tr_sgst_or_ugst = tr.charge_line_items.where(description: ["sgst_tax", "ugst_tax"]).last
        Rails.logger.info("******** SAP : cgst : #{tr_sgst_or_ugst.inspect}")
        cgst = list.try(:select) {|l| l.try(:[], "TAX_TYPE") == "CGST"}.try(:sum) {|t| t.try(:[], "TAX_AMT").try(:to_f)}
        Rails.logger.info("******** SAP: cgst : #{cgst}")
        sgst_or_ugst = list.try(:select) {|l| l.try(:[], "TAX_TYPE").in?(["UGST", "SGST"])}.try(:sum) {|t| t.try(:[], "TAX_AMT").try(:to_f)}
        Rails.logger.info("******* SAP sgst : #{sgst_or_ugst}")
        if tr_cgst.present? && tr_cgst.total_charge.to_f != cgst
          Rails.logger.info("SAP Customer Invoice Updating CGST: #{tr_cgst.total_charge.to_f} To #{cgst}")
          # tr_cgst.update_attributes(total_charge: cgst)
        end
        if tr_sgst_or_ugst.present? && tr_sgst_or_ugst.total_charge.to_f != sgst_or_ugst
          Rails.logger.info("SAP Customer Invoice Updating SGST/UGST: #{tr_sgst_or_ugst.total_charge.to_f} To #{sgst_or_ugst}")
          # tr_sgst_or_ugst.update_attributes(total_charge: sgst_or_ugst)
        end
      end
    end
  end

  def notify_users(state, json, response_hash)
    content = ["Prod - Invoice Id: #{ @invoice.try(:id)}"]
    Rails.logger.info("SapInvoiceMaster notify_users state: #{state}")
    Rails.logger.info("SapInvoiceMaster notify_users json: #{json}")
    Rails.logger.info("SapInvoiceMaster notify_users response_hash: #{response_hash}")
    content <<  "#{state} Request: <br/> #{JSON.pretty_generate(JSON.parse(json), {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    content << "<br/> Response: <br/> #{JSON.pretty_generate(response_hash, {space: '&nbsp;', space_before: '&nbsp;', object_nl: '<br/>', array_nl: '<br/>', indent: '&nbsp;'})}"
    mail_ids = ["#{ENV['MLLIT_EMAIL']}"]
    users = User.where(email: mail_ids)
    valid_emails = (mail_ids - users.map(&:email)) + users.select{|u| !u.is_disabled? && u.notify_by_email}.map(&:email)
    valid_emails = valid_emails.presence ||  ["#{ENV['MLLIT_EMAIL']}"]
    
    
    subject = "SAP Customer Invoice - Request & Response"
    body = content.join('<br/>') # Don't use `.html_safe` here for Sidekiq
    
    if SidekiqWorker.is_worker_active?(SendCustomNotificationEmailWorker)
      Rails.logger.info("custom-extension-sap_invoice_master sidekiq---SendCustomNotificationEmailWorker---")
    
      SendCustomNotificationEmailWorker.perform_async(
        "Company",           # Class name as string
        2,                   # Company ID
        valid_emails,        # Recipient emails
        subject,             # Subject
        body,                # Body (plain string)
        []                   # Attachments (empty array)
      )
    else
      Rails.logger.info("custom-extension-ba_notifier---delayed-job---")
    
      CustomNotificationMailer.send_later_with_options(
        { queue: 'custom_mail' },
        :mail_with_attachments,
        Company.find(2),
        valid_emails,
        subject,
        body.html_safe,     # Apply `.html_safe` here for rendering in the mailer
        []
      )
    end
  end

  def update_csv_file(request_json, _doc_no, _odn_no, time_taken)
    Rails.logger.info("SAP Writing To File #{Time.now}")
    CSV.open("/tmp/#{Date.today}InvoiceProvision.csv", "a+") do |csv| 
      if csv.count == 0
        csv << ["Invoice-Id", "EVENT", "SRC_SYS", "CO_CODE", "HEAD_CURR", "DOC_TYPE", "BUS_PLACE", "TRN_BATCHID", 
          "DOC_DATE", "POST_DATE", "PYMT_TRM",  "CUST_CODE",  "INV_AMOUNT", "HEAD_TEXT", "REFERENCE", "TAX_CODE", 
          "PLA_SUPPLY", "INTRNL_ORDR", "COST_CENTER", "HSN_CODE", "GL_ID", "ITEM_TEXT", "BASE_TYPE", "BASE_TRANSACTION", 
          "BASE_TRANSACTION_DATE", "TRANSC_CURRENCY", "ASSIGNMENT", "Invoice-Date", "DOC_TO_REVERSE_FY", "ProcessedOn", 
          "DOC_TO_REVERSE_NO", "DOC_NUM/MESSAGE", "ODN_NUM", "Time Taken (MM:SS)"]
        
      end
      request_hash = JSON.parse(request_json).try(:[], "Record").try(:first)
      if request_hash.try(:[], "ITEM_DETAILS").present?
        request_hash.try(:[], "ITEM_DETAILS").each do |cl|
          csv << [
            @invoice.id, request_hash.try(:[], "EVENT"), "SIPX", "1022", "INR", request_hash.try(:[], "DOC_TYPE"), 
            request_hash.try(:[], "BUS_PLACE"), request_hash.try(:[], "TRN_BATCHID"), request_hash.try(:[], "DOC_DATE"), 
            request_hash.try(:[], "POST_DATE"), request_hash.try(:[], "PYMT_TRM"), request_hash.try(:[], "CUST_CODE"), 
            request_hash.try(:[], "INV_AMOUNT"), request_hash.try(:[], "HEAD_TEXT"), request_hash.try(:[], "REFERENCE"), 
            request_hash.try(:[], "TAX_CODE"), request_hash.try(:[], "PLA_SUPPLY"), request_hash.try(:[], "INTRNL_ORDR"), 
            request_hash.try(:[], "COST_CENTER"), request_hash.try(:[], "HSN_CODE"), cl["GL_ID"], "", cl["BASE_TYPE"], 
            cl["BASE_TRANSACTION"], cl["BASE_TRANSACTION_DATE"], cl["TRANSC_CURRENCY"], "", @invoice.invoice_date, "", 
            Time.now, "", _doc_no, _odn_no, time_taken
          ]
        end
      else
        csv << [
          @invoice.id, "REV", "SIPX", "1022", "", "", "", "", "", request_hash.try(:[], "POST_DATE"), "", "", "", "", 
          request_hash.try(:[], "REFERENCE"), "", "", "", "", "", "","","","","","","", @invoice.invoice_date, 
          request_hash.try(:[], "DOC_TO_REVERSE_FY"), Time.now, "", _doc_no, _odn_no, time_taken
        ]
      end
    end
  end

  def send_invoice(event)
    #@event = event
    @direct_request = event.try(:[], :invoice).present?
    @invoice = @direct_request ? event.try(:[], :invoice) :  event.eventable
    @event_creator = event.creator unless @direct_request
    return true if @invoice.blank? || !@invoice.customer.try(:revenue_provision_required?) || Time.parse("15-08-2020").beginning_of_day >= @invoice.invoice_date
    if @direct_request #&& event.try(:[], :invoice).submitted?
      return true unless @invoice.submitted? && @invoice.number.present?   
      odn_no = post_revise
    #elsif direct_request
     # @invoice = event.try(:[], :invoice)
      #return unless @invoice.present? && @invoice.customer.try(:revenue_provision_required?)
      #Rails.logger.info("SAP Getting Here")
      #odn_no = post_submit
    else
      if event.event_type == Event::SUBMITTED
        post_submit
      elsif event.event_type == Event::PREPARED
        post_simulation
      #elsif event.event_type == Event::REVISE && !@invoice.vendor.can_request_revise_invoice?
      elsif event.event_type == Event::REVISE && (!@invoice.vendor.can_request_revise_invoice? || (@event_creator.present? && @event_creator.has_privilege?(:revise_invoice)))
        post_revise
      end
    end   
    return (@direct_request && odn_no.to_s.to_i.zero?) ? false : true
  end

  def validate_invoice_prepared_event(params)
    event = params[:event]
    return unless event.eventable.is_a?(Invoice)
    invoice = event.eventable
    return unless event.event_type == Event::PREPARED
    if invoice.transport_orders.map(&:service).flatten.compact.uniq.count > 1
      event.errors.add(:base, "Different Service Shipments cannot be added.")
    end
    if invoice.transport_orders.map(&:internal_order).flatten.compact.uniq.count > 1
      event.errors.add(:base, "Different IO Shipments cannot be added.")
    end
  end

  def post_simulation
    @transport_orders = @invoice.transport_orders
    Rails.logger.info("SAP Customer Invoice Sim Request: #{prepare_json}")   
    a = Time.now
    line_item_count = line_items.count
    #patch by subash - Increase time to 20 minutes for records more tan 1000 lineitems
    #ranges = {0..500 => 120, 501..1000 => 240, 1001..1500 => 600, 1501..2000 => 900, 2001..2500 => 1200, 2501..3000 => 1500, 3001..9999999 => 7200}
    ranges = {0..500 => 120, 501..1000 => 240, 1001..2500 => 1200, 2501..3000 => 1500, 3001..9999999 => 7200}
    read_timeout = ranges.select{|l| l === line_item_count }.try(:values).try(:first).presence || 120
    Rails.logger.info("SAP Customer Invoice Sim ID: #{@invoice.id} Read Timeout: #{read_timeout} Count: #{line_item_count}")
    res = HttpSender.new(customer_invoice_url, false, {read_timeout: read_timeout}).post_json(prepare_json)
    b = Time.at(Time.now - a).utc.strftime "%M:%S"
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info("SAP Customer Invoice Sim Response: #{response_hash}")
    # message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").try(:to_a).flatten.try(:last).try(:[], "MESSAGE")
    # message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").try(:to_a).flatten.try(:first).try(:[], "MESSAGE") if message.blank?
    message = if response_hash.present? && response_hash["Record"].present?
      record = response_hash["Record"].to_a.first
        if record && record["MESSAGE_DETAILS"].present?
          message_details = record["MESSAGE_DETAILS"].to_a
          message_details.last&.[]("MESSAGE") || message_details.first&.[]("MESSAGE")
        end
      end
    # Default to nil if nothing found
    message ||= nil
    Rails.logger.info("SAP Customer Invoice Sim Message: #{message.presence || 'No message received'}")
    generate_general_event("SAP Simulation Response: #{message}") if message.present?
    if SidekiqWorker.is_worker_active?(CsvFileUpdateWorker)
      Rails.logger.info("SapInvoiceMaster---post_simulation---CsvFileUpdateWorker---")
      CsvFileUpdateWorker.perform_in(20.seconds, prepare_json, message, "", b, @invoice&.id)
    else
      Rails.logger.info("SapInvoiceMaster---post_simulation---DelayedJob---")
      update_csv_file(prepare_json, message, "", b).delay
    end
    #notify_users("SIM", prepare_json, response_hash)
  end

  def post_submit
    return unless @invoice.submitted?
    unless (@invoice.invoice_date.end_of_month + 5.days).end_of_day >= Time.now
      generate_general_event("SAP-Submit Failed - Provision Period closed")
      return
    end
    #stopped till 3rd Apr
    #generate_general_event("SAP-Submit Failed - Stopped till 3rd Apr")
    #return
    @transport_orders = @invoice.transport_orders
    tr = @transport_orders.first
    if @invoice.contract_id != tr.contract_id || @invoice.provided_service_option_id != tr.provided_service_option_id
      @invoice.contract_id = tr.contract_id if @invoice.contract_id != tr.contract_id
      @invoice.provided_service_option_id = tr.provided_service_option_id if @invoice.provided_service_option_id != tr.provided_service_option_id
      @invoice.save
      @invoice.reload
    end
    Rails.logger.info("SAP Customer Invoice Submit Request: #{submit_json}, for inv : #{@invoice.inspect}")
    a = Time.now
    line_item_count = line_items.count
    #patch by subash - Increase time to 20 minutes for records more tan 1000 lineitems
    #ranges = {0..500 => 120, 501..1000 => 240, 1001..1500 => 600, 1501..2000 => 900, 2001..2500 => 1200, 2501..3000 => 1500, 3001..9999999 => 7200}
    ranges = {0..500 => 120, 501..1000 => 240, 1001..2500 => 1200, 2501..3000 => 1500, 3001..9999999 => 7200}
    read_timeout = ranges.select{|l| l === line_item_count }.try(:values).try(:first).presence || 120
    Rails.logger.info("SAP Customer Invoice Submit ID: #{@invoice.id} Read Timeout: #{read_timeout} Count: #{line_item_count} , for inv : #{@invoice.inspect}")
    res = HttpSender.new(customer_invoice_url, false, {read_timeout: read_timeout}).post_json(submit_json)
    b = Time.at(Time.now - a).utc.strftime "%M:%S"
    Rails.logger.info("SapInvoiceMaster post_submit before response_hash: #{res.body}, for inv : #{@invoice.inspect}")
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    Rails.logger.info("SapInvoiceMaster post_submit response_hash: #{response_hash}, for inv : #{@invoice.inspect}")
    valid_record = response_hash.try(:[],"Record").try(:detect) {|r| !r.try(:[], "ODN_NUM").to_i.zero?  }
    doc_no = valid_record.try(:[], "DOC_NO").presence || ""
    odn_no = valid_record.try(:[], "ODN_NUM").presence || ""
    fisc_year = valid_record.try(:[], "FISC_YEAR")
    message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").map{|m| m["MESSAGE"]}.try(:join)
    if SidekiqWorker.is_worker_active?(CsvFileUpdateWorker)
      Rails.logger.info("SapInvoiceMaster---post_submit---CsvFileUpdateWorker---")
      CsvFileUpdateWorker.perform_in(20.seconds, submit_json, doc_no.presence || message, odn_no, b, @invoice&.id)
    else
      Rails.logger.info("SapInvoiceMaster---post_submit---DelayedJob---")
      update_csv_file(submit_json, doc_no.presence || message, odn_no, b).delay
    end
    if odn_no.blank?
      notify_users("PST", submit_json, response_hash)
      generate_general_event("SAP-Submit Failed: Response -> #{message}")
      return true
      #raise ShipxException.new("SAP Invoice Submit Failed", @invoice)
      #send_later_with_options({queue: 'sap_invoice_submit', run_at: 1.hour.since}, :send_invoice, @event)
    else
      @invoice.update_attributes(number: odn_no.to_s, invoice_ref2: doc_no.to_s, invoice_ref1: fisc_year, publish_to_customer: true, updater_id: user&.id) if odn_no.present? && doc_no.present?
      generate_general_event("SAP-Submit: Received ODN_NUM : #{odn_no} and DOC_NUM: #{doc_no}") if response_hash.present?
      Rails.logger.info("SAP-Submit: Received ODN_NUM : #{odn_no} and DOC_NUM: #{doc_no}")
      update_gst_charges(response_hash)
      @invoice.current_provision_details.update_all(status: ProvisionDetail::CLOSED)
    end
    Rails.logger.info("SAP Customer Invoice Submit Response: #{response_hash}")
    notify_users("PST", submit_json, response_hash)
    odn_no
  end

  def post_revise
    #stopped till 3rd Apr
    #generate_general_event("SAP Revise Failed: Stopped till 3rd Apr")
    #return
    @transport_orders = @invoice.transport_orders
    Rails.logger.info("SAP Customer Invoice Revise Request: #{revise_json}")
    a = Time.now
    res = HttpSender.new(customer_revise_invoice_url).post_json(revise_json)
    b = Time.at(Time.now - a).utc.strftime "%M:%S"
    Rails.logger.info("SAP Customer Invoice Revise Response #{res.body}")
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    doc_no = response_hash.try(:[],"Record").try(:first).try(:[], "REVERSAL_DOC_NO").presence || ""
    odn_no = response_hash.try(:[],"Record").try(:first).try(:[], "REVERSAL_DOC_ODN").presence || ""
    odn_no = response_hash.try(:[],"Record").try(:last).try(:[], "REVERSAL_DOC_ODN").presence || "" if odn_no.to_i.zero?
    message = response_hash.try(:[],"Record").try(:first).try(:[], "MESSAGE_DETAILS").try(:map){|m| m["MESSAGE"]}.try(:join)
    if SidekiqWorker.is_worker_active?(CsvFileUpdateWorker)
      Rails.logger.info("SapInvoiceMaster---post_revise---CsvFileUpdateWorker---")
      CsvFileUpdateWorker.perform_in(20.seconds, revise_json, doc_no.presence || message, odn_no, b, @invoice&.id)
    else
      Rails.logger.info("SapInvoiceMaster---post_revise---DelayedJob---")
      update_csv_file(revise_json, doc_no.presence || message, odn_no, b).delay
    end
    if odn_no.present? && doc_no.present? && !odn_no.to_i.zero?
      @invoice.update_attributes(invoice_ref3: odn_no.to_s, number: "",revise_requested: false, updater_id: user&.id)
      generate_general_event("SAP-Revise: Received ODN_NUM : #{odn_no} and DOC_NUM: #{doc_no}") if response_hash.present?
      #send_later_with_options({queue: 'new_provision_from_invoice_revise', run_at: 2.hour.since}, :generate_new_provisions)
      #send_later(:generate_new_provisions)
    else
      @invoice.update_attributes(revise_requested: true, updater_id: user&.id)
      message = response_hash.try(:[],"Record").try(:map){|m| m["MESSAGE"]}.try(:join) if message.blank?
      generate_general_event("SAP Revise Failed: Response -> #{message}")
      return odn_no.presence || true
      #raise ShipxException.new("SAP Invoice Revise Failed", @invoice) if !@direct_request
    end 
    Rails.logger.info("SAP Customer Invoice Revise Response: #{response_hash}")
    notify_users("REV", revise_json, response_hash)
    odn_no
  end

  def generate_general_event(message = "") 
      invoice.events.create!(:creator_id => user&.id,
                            :reported_by => user.try(:name),
                            :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(invoice.class.name, Event::GENERAL).try(:id),
                            :occurred_at => Time.current,
                            :description => message
                            )
  end

  def generate_new_provisions
    @transport_orders.each do |tr|
      tr.generate_provision_offline
    end
  end

  private

  def submit_json
    @submit_json ||= { Record:
      [
        { EVENT: "PST", SRC_SYS: "SIPX", CO_CODE: "1022", HEAD_CURR: "INR", DOC_TYPE: "DR", BUS_PLACE: business_place, TRN_BATCHID: batch_id,
                DOC_DATE: invoice_date, POST_DATE: invoice_date, PYMT_TRM: payment_terms, CUST_CODE: invoice_to_code,
                INV_AMOUNT: total_amount, HEAD_TEXT: invoice_number, REFERENCE: invoice_number,  TAX_CODE: tax_code,
                PLA_SUPPLY: invoice_to_state,  INTRNL_ORDR: internal_order_number, COST_CENTER: cost_center, HSN_CODE: service_code,
                ITEM_DETAILS: line_items
            }
          ]
      }.to_json
  end

  def prepare_json
    @prepare_json ||= { Record:
      [
        { EVENT: "SIM", SRC_SYS: "SIPX", CO_CODE: "1022", HEAD_CURR: "INR", DOC_TYPE: "DR", BUS_PLACE: business_place, TRN_BATCHID: batch_id,
                DOC_DATE: current_date, POST_DATE: current_date, PYMT_TRM: payment_terms, CUST_CODE: invoice_to_code,
                INV_AMOUNT: total_amount, HEAD_TEXT: invoice_number, REFERENCE: invoice_number,  TAX_CODE: tax_code,
                PLA_SUPPLY: invoice_to_state,  INTRNL_ORDR: internal_order_number, COST_CENTER: cost_center, HSN_CODE: service_code,
                ITEM_DETAILS: line_items
            }
          ]
      }.to_json
  end

  def line_items
    line_items = []
    @transport_orders.each do |lr|
      lr_level_hash = lr_level_json(lr)
      selected_charge_types = ["service_tax", "igst_tax", "cgst_tax", "sgst_tax", "ugst_tax"]
      gl_codes.group_by(&:name).each do |name, gls|    
        next if gls.count == 1 && gls.first.reference_1 == "Other Charges"
        charge = 0
        lr.charges.each do |k,v| 
          if gls.map(&:reference_1).include?(k.titleize)
            selected_charge_types << k
            charge += v
          end
        end
        line_items << lr_level_hash.merge(charge_level_json(name, charge)) if charge.to_f != 0
      end
      other_charge = lr.charges.sum { |k, v| selected_charge_types.include?(k) ? 0 : v }
      line_items << lr_level_hash.merge(charge_level_json(other_charge_gl_code, other_charge)) if other_charge.to_f != 0
    end
    line_items.flatten
  end

  def charge_level_json(id, charge)
    { GL_ID: id, TRANSC_CURRENCY: (charge.to_f > 0 ? ("-" + charge.try(:to_s)) : charge.to_f.abs)}
  end

  def lr_level_json(lr)
    { INTRNL_ORDR: internal_order_number, BASE_TYPE: transport_order_type(lr), BASE_TRANSACTION: transport_order_number(lr), BASE_TRANSACTION_DATE: transport_order_transaction_date(lr),
           CUST_CODE2: invoice_to_code, HSN_CODE: service_code,  ASSIGNMENT: "", TAX_CODE: tax_code, ITEM_TEXT: ""
    }
  end

  def revise_json
    @revise_json ||= { Record: 
      [{ 
        EVENT: "REV", SRC_SYS: "SIPX", CO_CODE: "1022", REV_REASON: "01",
        DOC_TO_REVERSE_NO: doc_number, REFERENCE: invoice_number, DOC_TO_REVERSE_FY: doc_date, POST_DATE: current_date
      }]
    }.to_json
  end

  def is_taxable?
    return false if invoice.provided_service_option.provided_service.service_tax_exempt?
    return false unless contract.is_taxable?
    return false unless Gst.is_gst?(contract_service, invoice_date)
    true
  end

  def contract_service
    @contract_service ||= invoice.contract_service
  end

  def invoice_number
    @invoice_number ||= invoice.number.presence || ""
  end

  def gl_codes
    return @gl_codes if @gl_codes.present?
    if internal_company?
      @gl_codes ||= CategoryCode.where(category: "MLL-SAP-Revenue General Ledger", reference_2: "Y")
    else
      @gl_codes ||= CategoryCode.where(category: "MLL-SAP-Revenue General Ledger", reference_2: "N")
    end
    @gl_codes
  end

  def other_charge_gl_code
    @other_charge_gl_code ||= gl_codes.where(reference_1: "Other Charges").last.try(:name)
  end

  def internal_company?
    internal_order.try(:group) == "Y" ? true : false    
  end

  def doc_date
    invoice.invoice_ref1.presence ||  "2021"
    #Time.now.try(:strftime, '%Y')
  end

  def doc_number
    ""
  end

  def transport_order_type(lr)
    return "TOPAY" if lr.to_pay?
    case lr.type
      when "Lr" then "SHIPXLR"
      when "TripOrder" then "STRIP"
      when "AttachedVehicleOrder" then "VEHICLE_NO"
      else ""
    end
  end

  def transport_order_number(lr)
    return lr.number if lr.is_a?(Lr)
    lr.try(:transport_order_reference)
  end

  def transport_order_transaction_date(lr)
    (contract.try(:when_to_provision) == "dispatched" ? lr.try(:dispatch_date).try(:strftime, '%Y%m%d') : lr.delivered_at.try(:strftime, '%Y%m%d')).presence || lr.transaction_date.try(:strftime, '%Y%m%d').presence || Time.now.try(:strftime, '%Y%m%d')
    #(Time.now - 3.month).try(:strftime, '%Y%m%d')
  end


  def batch_id
    @batch_id = submit_count > 1 ? (invoice.id.to_s + "-#{submit_count}") : invoice.id
  end

  def submit_count
    @submit_count = invoice.events.where(event_type: Event::SUBMITTED).count
  end

  def invoice_date
    @invoice_date ||= invoice.try(:invoice_date).try(:strftime, '%Y%m%d')
    #(Time.now - 4.month).try(:strftime, '%Y%m%d')
  end

  def current_date
    @current_date ||= Time.now.try(:strftime, '%Y%m%d')
    #(Time.now - 4.month).try(:strftime, '%Y%m%d')
  end

  def total_amount
    @total_amount ||= "-" + invoice.try(:total_invoice_amount).to_s
  end

  def payment_terms
    @payment_terms ||= invoice.try(:payment_terms).presence || ""
  end

  def business_place
    @business_place ||= sap_params[:region_master].try(:values).try(:to_a).detect{ |l| l[:state] == invoice_from.try(:state)}.try(:[], :code).try(:to_s)
  end

  def contract
    @contract ||= invoice.try(:contract)
  end

  def tax_categories
    tax_categories ||= CategoryCode.where(category: "MLL-SAP-Tax Code", name: service_code)
  end

  def tax_code
    return @tax_code if @tax_code.present?
    if invoice.tax_exempt? && is_taxable?
      @tax_code = "A0"
    elsif invoice.service_tax == 0
      @tax_code = "D0"
    else
      if Gst.is_utgst_applicable?(invoice) || Gst.same_state?(invoice)
        @tax_code = tax_categories.detect{|c| c.reference_1.include?("CGST")}.try(:reference_2)
      elsif Gst.igst(contract_service, invoice_date) > 0
        @tax_code = tax_categories.detect{|c| c.reference_1 == "IGST"}.try(:reference_2) 
      else
        @tax_code = tax_categories.detect{|c| c.reference_1.include?("CGST")}.try(:reference_2) 
      end
    end
    @tax_code
  end

  def invoice_to
    @invoice_to ||= contract.try(:invoice_to).presence || invoice.try(:customer_address)
  end

  def invoice_from
    @invoice_from ||= contract.try(:invoice_from).presence || invoice.try(:vendor_address)
  end

  def invoice_to_code
    @invoice_to_code ||= invoice_to.try(:code).presence || ""
  end

  def invoice_to_state
    @invoice_to_state ||= sap_params[:region_master].detect{ |l, v| v[:state] == invoice_to.try(:state)}.try(:first).try(:to_s)
  end

  # def internal_order
  #   @internal_order ||= contract.try(:internal_order)
  # end

  def internal_order
    return @internal_order if defined?(@internal_order)

    contract = invoice&.contract
    transport_order = invoice&.transport_orders&.first
    if contract&.original_shipper_group_id.present? && contract&.group_data.present?
      group_data = JSON.parse(contract.group_data)
      shipper_id = transport_order&.shipper&.id

      Rails.logger.info "Logger: Checking group-level internal order. Contract: #{contract.inspect}, Group Data: #{contract.group_data.inspect}, Shipper ID: #{shipper_id.inspect}"

      matching_row = group_data.values.find { |row| row["rowId"] == "row-#{shipper_id}" }

      if matching_row && matching_row["internalOrder"]
        @internal_order = InternalOrder.find_by(id: matching_row["internalOrder"])
        Rails.logger.info "Logger: Found group-level internal order: #{@internal_order&.id}, Row Data: #{matching_row.inspect}"
      end
    end

    @internal_order ||= contract&.internal_order
  end

  def internal_order_number
    @internal_order_number ||= internal_order.try(:number)
  end

  def cost_center
    @cost_center ||= contract.try(:cost_center).presence || ""
  end

  def service_code
    @service_code ||= invoice.try(:hsn_code).presence || ""
  end

end


