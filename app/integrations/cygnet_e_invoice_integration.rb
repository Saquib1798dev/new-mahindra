class CygnetEInvoiceIntegration < ServiceProviderEInvoiceIntegration
  attr_reader :invoice
  class << self
    
    def cygnet_params
      return @cygnet_params if @cygnet_params
        begin
          _params = YAML.load_file('app/custom_extensions/cygnet_attributes.yml')
        rescue
          puts("########## Unable to load cygnet_params integration config (Cygnet PARAMS)")
          Rails.logger.info("########## Unable to load cygnet integration (cygnet-PARAMS) config")
          _params = Hash.new
        end
      @cygnet_params = _params
    end

    def location_names
      return @location_names if @location_names
        begin
          _params = YAML.load_file('app/custom_extensions/cygnet_location_attributes.yml')
        rescue
          puts("########## Unable to load Cygnet integration config (Location PARAMS)")
          Rails.logger.info("########## Unable to load cygnet integration (Location-PARAMS) config")
          _params = Hash.new
        end
      @location_names = _params.try(:[], :location_names)
    end

    def get_state_code(_state)
      return nil unless _state.present?
      _code = case
              when _state.upcase == "JAMMU AND KASHMIR"           then 1
              when _state.upcase == "HIMACHAL PRADESH"            then 2
              when _state.upcase == "PUNJAB"                      then 3
              when _state.upcase == "CHANDIGARH"                  then 4
              when _state.upcase == "UTTARAKHAND"                 then 5
              when _state.upcase == "HARYANA"                     then 6
              when _state.upcase == "DELHI"                       then 7
              when _state.upcase == "RAJASTHAN"                   then 8
              when _state.upcase == "UTTAR PRADESH"               then 9
              when _state.upcase == "BIHAR"                       then 10
              when _state.upcase == "SIKKIM"                      then 11
              when _state.upcase == "ARUNACHAL PRADESH"           then 12
              when _state.upcase == "NAGALAND"                    then 13
              when _state.upcase == "MANIPUR"                     then 14
              when _state.upcase == "MIZORAM"                     then 15
              when _state.upcase == "TRIPURA"                     then 16
              when _state.upcase == "MEGHALAYA"                   then 17
              when _state.upcase == "ASSAM"                       then 18
              when _state.upcase == "WEST BENGAL"                 then 19
              when _state.upcase == "JHARKHAND"                   then 20
              when _state.upcase == "ORISSA"                      then 21
              when _state.upcase == "CHHATTISGARH"                then 22
              when _state.upcase == "MADHYA PRADESH"              then 23
              when _state.upcase == "GUJARAT"                     then 24
              when _state.upcase == "DAMAN AND DIU"               then 25
              when _state.upcase == "DADRA AND NAGAR HAVELI"      then 26
              when _state.upcase == "MAHARASHTRA"                 then 27
              when _state.upcase == "KARNATAKA"                   then 29
              when _state.upcase == "GOA"                         then 30
              when _state.upcase == "LAKSHADWEEP ISLANDS"         then 31
              when _state.upcase == "KERALA"                      then 32
              when _state.upcase == "TAMIL NADU"                  then 33
              when _state.upcase == "PONDICHERRY"                 then 34
              when _state.upcase == "ANDAMAN AND NICOBAR ISLANDS" then 35
              when _state.upcase == "TELANGANA"                   then 36
              when _state.upcase == "ANDHRA PRADESH"              then 37
              when _state.upcase == "OTHER TERRITORY"             then 97
              when _state.upcase == "OTHER COUNTRY"               then 99
              end
      return _code
    end

    def user
      @user ||= User.find_by_login("cygnet_api")
    end

    def authenticate_url
      @authenticate_url ||=cygnet_params["authenticate_url"]
      Rails.logger.warn("cygnet | No URL specified for Authenticate E-Invoice") unless @authenticate_url.present?
      @authenticate_url.presence || ""
    end

    def submit_url
      @submit_url ||= cygnet_params["submit_url"]
      Rails.logger.warn("cygnet | No URL specified for Post E-Invoice") unless @submit_url.present?
      @submit_url.presence || ""
    end

    def cancel_url
      @cancel_url ||= cygnet_params["cancel_url"]
      Rails.logger.warn("cygnet | No URL specified for Customer Cancel E-Invoice") unless @cancel_url.present?
      @cancel_url.presence || ""
    end

    def status_url
      @status_url ||= cygnet_params["status_url"]
      Rails.logger.warn("cygnet | No URL specified for Status") unless @status_url.present?
      @status_url.presence || ""
    end

    def user_name
      @user_name ||= cygnet_params["user_name"]
      Rails.logger.warn("cygnet | No User Specified") unless @user_name.present?
      @user_name.presence || ""
    end

    def password
      @password ||= cygnet_params["password"]
      Rails.logger.warn("cygnet | No password Specified") unless @password.present?
      @password.presence || ""
    end

    def auth_header
      @auth_header ||= cygnet_params["auth_header"]
      Rails.logger.warn("cygnet | No auth_header Specified") unless @password.present?
      @auth_header.presence || {}
    end

    def get_auth_token
      Rails.logger.info("cygnet Customer Invoice Authenticate Request: #{authenticate_json} header: #{auth_header}")
      res = HttpSender.new(authenticate_url).post_json(authenticate_json, auth_header)
      response_hash = JSON.parse(res.body).to_h.presence || {}
      _access_token = response_hash["token"]
      token_expiry_in_seconds = response_hash["expiryTimeInMinutes"].try(:to_i) * 60
      ActiveRecord::Base.cache_write(token_expiry_in_seconds, 'cygnet_invoice_access_token', 2, _access_token)
      _access_token
    end

    def authenticate_json
      {
        forceRefresh: false,
        username: user_name,
        password: password
      }.to_json
    end

    def auth_token
      auth_token = ActiveRecord::Base.cache_read('cygnet_invoice_access_token', 2)
      auth_token ||= get_auth_token
    end

    def cygnet_header
      {"auth-token": auth_token}
    end
  end

  def initialize(invoice)
    @invoice = invoice
  end

  def user_mandatory?
    true
  end

  def user
    CygnetEInvoiceIntegration.user
  end

  class CygnetEInvoiceIntegration::Post
    attr_reader :invoice, :status, :message, :number, :qr_code, :cancel_expire_date

    def initialize(invoice)
      @invoice = invoice
    end

    def submit
      Rails.logger.info("cygnet Customer Invoice Submit Request: #{submit_json}")
      Rails.logger.info("Start cygnet e-invoice")
      # opts = { read_timeout: 20, open_timeout: 10 }
      # res = HttpSender.new(CygnetEInvoiceIntegration.submit_url, false, opts).post_json(submit_json, CygnetEInvoiceIntegration.cygnet_header)
      opts = { open_timeout: 30, read_timeout: 30 }
      res = HttpSender.new(CygnetEInvoiceIntegration.submit_url, false, opts).post_json(submit_json, CygnetEInvoiceIntegration.cygnet_header)
      Rails.logger.info("End cygnet e-invoice")
      response_hash = JSON.parse(res.body.presence || "{}")
      reference = response_hash.is_a?(Hash) ? response_hash.try(:[], "referenceId") : ''
      if reference.blank?
        @status = Invoice::REJECTED
        @message = "E-Invoice Post Request Failed"
      else
        ActiveRecord::Base.cache_write(24.hours.to_i, 'cygnet_invoice_reference', "2 - #{ invoice.id} - #{ invoice.number}", reference)
        @message = "E-Invoice Requested: Received Ref: #{reference}"
        @status = Invoice::PENDING
        # get_status(reference)
        get_status(reference, opts)
      end
      OpenStruct.new(status: status, message: message, number: number, qr_code: qr_code, cancel_expire_date: cancel_expire_date)
    end

    # old code for the get status
    def get_status_old(reference)
      reference ||= ActiveRecord::Base.cache_read('cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}")
      Rails.logger.info("cygnet Customer Invoice status Request: #{reference}")
      return if reference.blank?
      status_url = CygnetEInvoiceIntegration.status_url + "?referenceId=#{reference}"
      res = HttpSender.new(status_url).get(CygnetEInvoiceIntegration.cygnet_header)
      response_hash = JSON.parse(res.body).presence || {}
      Rails.logger.info("cygnet Customer Invoice status Response: #{response_hash}")
      if response_hash.is_a?(Hash) && response_hash["status"] == "IP"
        get_status(reference)
      elsif response_hash.is_a?(Hash) && response_hash["status"] == "P"
        @status = Invoice::SUBMITTED
        @number = response_hash["dataReport"].first["eInv"]["irn"]
        @qr_code = response_hash["dataReport"].first["eInv"]["qrCode"]
        @message = "E-Invoice Submitted with Number: #{number}"
        @cancel_expire_date = (Time.now + 24.hours)
        ActiveRecord::Base.cache_delete('cygnet_invoice_reference',  "2 - #{invoice.id} - #{invoice.number}")
      else
        _message = response_hash["validationReport"].try(:map) {|j| j.try(:[], "propertyErrors").try(:map) {|l| l.try(:[], "errors").try(:map) {|k| k.try(:[], "message") }.join(', ') }.join(', ')}.join(', ') if response_hash["validationReport"].present?
        @message = "E-Invoice Submit Status request failed - Response: #{_message.presence || nil}"
        @status = Invoice::REJECTED
      end
    end

    # new code for the e-invoice rejection process.
    def get_status(reference, opts = {})
      reference ||= ActiveRecord::Base.cache_read('cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}")
      Rails.logger.info("cygnet Customer Invoice status Request: #{reference}")
      return if reference.blank?

      status_url = CygnetEInvoiceIntegration.status_url + "?referenceId=#{reference}"
      res = HttpSender.new(status_url, false, opts).get(CygnetEInvoiceIntegration.cygnet_header)
      response_hash = JSON.parse(res.body).presence || {}

      Rails.logger.info("cygnet Customer Invoice status Response: #{response_hash}")

      if response_hash.is_a?(Hash) && response_hash["status"] == "IP"
        get_status(reference, opts)  # pass opts in recursive call
      elsif response_hash["status"] == "YNS"
        get_status(reference, opts)
      elsif response_hash.is_a?(Hash) && response_hash["status"] == "P"
        @status = Invoice::SUBMITTED
        @number = response_hash["dataReport"].first["eInv"]["irn"]
        @qr_code = response_hash["dataReport"].first["eInv"]["qrCode"]
        @message = "E-Invoice Submitted with Number: #{number}"
        @cancel_expire_date = Time.now + 24.hours
        ActiveRecord::Base.cache_delete('cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}")
      else
        _message = response_hash["validationReport"]&.map do |j|
          j["propertyErrors"]&.map do |l|
            l["errors"]&.map { |k| k["message"] }.join(', ')
          end.join(', ')
        end.join(', ') if response_hash["validationReport"].present?

        @message = "E-Invoice Submit Status request failed - Response: #{_message.presence || nil}"
        @status = Invoice::REJECTED
      end
    end


    def submit_json
      {
        generateEInvoiceOnly: "Y",
        data: [
          {
            locationGstin: location_gst,
            locationName: location_name,
            returnPeriod: return_period,
            documentNumber: doc_number,
            documentDate: doc_date,    
            billFromGstin: location_gst,
            billFromLegalName: "Mahindra Logistic Limited",
            billFromAddress1: from_address_line1,
            billFromAddress2: from_address_line2,
            billFromCity: bill_from_city,
            billFromStateCode: invoice_from_state,
            billFromPincode: bill_from_pincode,
            dispatchFromGstin: location_gst,
            billToGstin: bill_to_gstin,
            billToLegalName: bill_to_legalme,
            billToAddress1: to_address_line1,
            billToAddress2: to_address_line2,
            billToCity: bill_to_city,
            billToStateCode: invoice_to_state,
            billToPincode: bill_to_pincode,
            shipToGstin: bill_to_gstin,
            shipToLegalName: bill_to_legalme,
            shipToAddress1: to_address_line1,
            shipToAddress2: to_address_line2,
            shipToCity: bill_to_city,
            shipToStateCode: invoice_to_state,
            shipToPincode: bill_to_pincode,
            pos: invoice_to_state,
            documentValue: total_charge,
            reverseCharge: "N",
            claimRefund: "N",
            underIgstAct: "N",
            refundEligibility: "N",
            availProvisionalItc: "N",
            hsn: hsn_code,        
            purpose: "EINV",
            autoPushOrGenerate: "EINV",
            documentType: "INV",
            supplyType: "S",
            transactionType: "B2B",
            taxpayerType: "REG",
            portCode: "",
            custom1: invoice.additional_ref_data["custom1"].presence || "",
            custom2: invoice.additional_ref_data["custom2"].presence || "",
            custom3: invoice.additional_ref_data["custom3"].presence || "",
            custom4: invoice.additional_ref_data["custom4"].presence || "",
            custom5: invoice.additional_ref_data["custom5"].presence || "",
            custom6: invoice.additional_ref_data["custom6"].presence || "",
            custom7: invoice.additional_ref_data["custom7"].presence || "",
            custom8: invoice.additional_ref_data["custom8"].presence || "",
            custom9: invoice.additional_ref_data["custom9"].presence || "",
            custom10: invoice.additional_ref_data["custom10"].presence || "",
            items: items,
          }
        ]
      }.to_json
    end

    def items
       invoice.transport_orders.each_with_index.map{ |tr, index|
        { 
          serialNumber: index + 1, 
          isService: "Y", 
          hsn: hsn_code, 
          itemDescription: item_name(tr), 
          uqc: "OTH", 
          quantity: "1", 
          rate: tax_rate(tr), 
          pricePerQuantity: without_tax(tr), 
          grossAmount: without_tax(tr), 
          taxableValue: without_tax(tr), 
          igstAmount: igst_amount(tr),
          cgstAmount: cgst_amount(tr), 
          sgstAmount: sgst_amount(tr),
          itemTotal: item_total(tr), 
          taxType: "Taxable"
        }
      }
    end

    def invoice_to
      @invoice_to ||= invoice.try(:customer_address).presence || @contract.try(:invoice_to)
    end

    def invoice_from
      @invoice_from ||= invoice.try(:vendor_address).presence || @contract.try(:invoice_from)
    end

    def invoice_from_state
      @invoice_from_state ||= CygnetEInvoiceIntegration.get_state_code(invoice_from.try(:state))
    end

    def invoice_to_state
      @invoice_to_state ||= CygnetEInvoiceIntegration.get_state_code(invoice_to.try(:state))
    end

    def location_gst
      invoice_from.gst_no.presence || ''
    end

    def location_names
      CygnetEInvoiceIntegration.location_names
    end

    def location_name
      location_names.detect{|l, v| l.to_s == invoice_from.try(:state).try(:upcase)}.try(:last).try(:[], :location_name).to_s.presence || location_names[:DEFAULT][:location_name].presence || "MAHINDRA LOGISTICS MAHARASHTRA"
    end

    def return_period
      invoice.invoice_date.try(:strftime, '%m%Y')
    end

    def doc_number
      invoice.number
    end

    def doc_date
      invoice.invoice_date.try(:strftime, '%d-%m-%Y')
    end

    def from_address_line1
      invoice_from.address_line1.presence || ""
    end

    def from_address_line2
      invoice_from.address_line2.presence || ""
    end

    def bill_from_city
      invoice_from.city 
    end

    def bill_from_pincode
      invoice_from.pin
    end

    def bill_to_gstin
      invoice_to.gst_no.presence || ''
    end

    def bill_to_legalme
      invoice_to.name
    end

    def to_address_line1
      invoice_to.address_line1
    end

    def to_address_line2
      invoice_to.address_line2
    end

    def bill_to_city
      invoice_to.city
    end

    def bill_to_pincode
      invoice_to.pin 
    end

    def total_charge
      invoice.total_charge
    end

    def hsn_code
      @hsn_code ||= invoice.try(:hsn_code).presence || ""
    end

    def item_name(lr)
      return lr.number if lr.is_a?(Lr)
      lr.try(:transport_order_reference)
    end

    def tax_rate(lr)
      rate = 0
      rate += Gst.cgst(lr.service, Time.now) if lr.charges["cgst_tax"].present? 
      rate += Gst.sgst(lr.service, Time.now) if lr.charges["sgst_tax"].present? 
      rate += Gst.igst(lr.service, Time.now) if lr.charges["igst_tax"].present?
      rate
    end

    def without_tax(tr)
      tr.total_charge.to_f - tr.service_tax.to_f
    end

    def igst_amount(tr)
      tr.igst_amount == 0 ? '' : tr.igst_amount
    end

    def cgst_amount(tr)
      tr.cgst_amount == 0 ? '' : tr.cgst_amount
    end

    def sgst_amount(tr)
      tr.sgst_amount == 0 ? '' : tr.sgst_amount
    end

    def item_total(tr)
      tr.total_charge
    end

  end

  class CygnetEInvoiceIntegration::Cancel
    attr_reader :invoice, :status, :message, :number

    def initialize(invoice)
      @invoice = invoice
    end
    
    def cancel
      Rails.logger.info("cygnet Customer Invoice Cancel Request: #{cancel_json}")
      res = HttpSender.new(CygnetEInvoiceIntegration.cancel_url).post_json(cancel_json, CygnetEInvoiceIntegration.cygnet_header)
      Rails.logger.info("cygnet Customer Invoice Cancel Response: #{res.body}")
      response_hash = JSON.parse(res.body.presence || "{}")
      reference = response_hash.is_a?(Hash) ? response_hash.try(:[], "referenceId") : ''
      if reference.blank?
        @status = Invoice::SUBMITTED
        @message = "E-Invoice Cancel Request Failed"
      else
        ActiveRecord::Base.cache_write(24.hours.to_i, 'cygnet_invoice_reference', "2 - #{ invoice.id} - #{ invoice.number}", reference)
        @message = "E-Invoice Requested: Received Ref: #{reference}"
        @status = Invoice::PENDING
        get_status(reference)
      end
      OpenStruct.new(status: status, message: message, number: number)
    end

    def get_status(reference=nil)
      reference ||= ActiveRecord::Base.cache_read('cygnet_invoice_reference', "2 - #{invoice.id} - #{invoice.number}")
      Rails.logger.info("cygnet Customer Invoice Cancel status Request: #{reference}")
      return if reference.blank?
      status_url = CygnetEInvoiceIntegration.status_url + "?referenceId=#{reference}"
      res = HttpSender.new(status_url).get(CygnetEInvoiceIntegration.cygnet_header)
      Rails.logger.info("cygnet Customer Invoice Cancel status Response: #{res.body}")
      response_hash = JSON.parse(res.body).presence || {}
      if response_hash.is_a?(Hash) && response_hash["status"] == "IP"
        get_status(reference)
      elsif response_hash.is_a?(Hash) && response_hash["status"] == "P"
        @status = Invoice::CANCELED
        @message = "E-Invoice Cancelled"
        ActiveRecord::Base.cache_delete('cygnet_invoice_reference',  "2 - #{invoice.id} - #{invoice.number}")
      else
        _message = response_hash["validationReport"].try(:map) {|j| j.try(:[], "propertyErrors").try(:map) {|l| l.try(:[], "errors").try(:map) {|k| k.try(:[], "message") }.join(', ') }.join(', ')}.join(', ')
        @message = "E-Invoice Cancel Status failed - Response: #{_message}"
        @status = Invoice::SUBMITTED
      end
    end

    def cancel_json
      {
        reason: reason,
        remarks: remarks,
        criterias: [
          {
            locationGstin: location_gst,
            locationName: location_name,
            documentNumber: doc_number,
            documentDate: doc_date,
            supplyType: "S",
            billFromGstin: location_gst,
            portCode: ""
          }
        ]
      }.to_json
    end

    def reason
      invoice.e_invoice_cancel_reason
    end

    def remarks
      invoice.e_invoice_cancel_remark.presence || reason
    end

    def invoice_to
      @invoice_to ||= invoice.try(:customer_address).presence || @contract.try(:invoice_to)
    end

    def invoice_from
      @invoice_from ||= invoice.try(:vendor_address).presence || @contract.try(:invoice_from)
    end

    def invoice_from_state
      @invoice_from_state ||= CygnetEInvoiceIntegration.get_state_code(invoice_from.try(:state))
    end

    def invoice_to_state
      @invoice_to_state ||= CygnetEInvoiceIntegration.get_state_code(invoice_to.try(:state))
    end

    def location_gst
      invoice_from.try(:gst_no).presence || ''
    end

    def location_names
      CygnetEInvoiceIntegration.location_names.presence || []
    end

    def location_name
      location_names.detect{|l, v| l.to_s == invoice_from.try(:state).try(:upcase)}.try(:last).try(:[], :location_name).to_s.presence || location_names[:DEFAULT][:location_name].presence || "MAHINDRA LOGISTICS MAHARASHTRA"
    end

    def return_period
      invoice.invoice_date.try(:strftime, '%m%Y')
    end

    def doc_number
      invoice.number
    end

    def doc_date
      invoice.invoice_date.try(:strftime, '%d-%m-%Y')
    end

  end
end
