class MNMShipxSAPIntegrator
  class << self
    def sap_params
      return @sap_params if @sap_params
      begin
        _params = YAML.load_file('app/custom_extensions/mnm_sap_params.yml')
      rescue 
        puts("########## Unable to load sap integration config")
        Rails.logger.info("########## Unable to load sap integration config")
        _params = Hash.new
      end
      @sap_params = _params
    end
  
    def wsdl
      wsdl = sap_params[:wsdl]
      Rails.logger.warn("No wsdl pecified for sap") unless wsdl.present?
      wsdl
    end

    def basic_auth_user
      sap_params[:basic_auth_user]
    end

    def basic_auth_password
      sap_params[:basic_auth_password]
    end

    def skip_ssl_verify
      sap_params[:skip_ssl_verify].present?
    end

    def dispatch_method
      sap_params[:dispatch_method].presence
    end

    def dispatch_response
      sap_params[:dispatch_response].presence
    end

    def valid_facility_codes
      sap_params[:valid_facility_codes].presence
    end
  end

  def initialize
    # stub
  end

  def notify_dispatch(event)
raise ShipxException.new("M&M SAP: integration disabled for maintenance", self)
    lr = event.try(:eventable)
    return nil unless lr.present? && lr.is_a?(Lr)
    valid_facility_codes = MNMShipxSAPIntegrator.valid_facility_codes
    return nil if valid_facility_codes.present? && !valid_facility_codes.include?(lr.consignor_address.try(:code))
    resp = nil

    begin
      _message = DispatchRequest.new(lr).message
      resp = DispatchResponse.new(client.call(MNMShipxSAPIntegrator.dispatch_method, message: _message)) if _message.present?
    rescue => e
      raise ShipxException.new("M&M SAP: LR dispatch: Error #{ErrorHandler.new(e)}", self)
    end

    raise ShipxException.new("M&M SAP: LR dispatch error: #{resp.error_message}", self) if resp.present? && resp.invalid?
  end

  private

  def client
    Savon.client do |globals|
      globals.ssl_verify_mode :none if MNMShipxSAPIntegrator.skip_ssl_verify
      globals.wsdl MNMShipxSAPIntegrator.wsdl
      globals.basic_auth [MNMShipxSAPIntegrator.basic_auth_user, MNMShipxSAPIntegrator.basic_auth_password]
      globals.no_message_tag true
      globals.log false
      globals.unwrap true
    end
  end
end

class MNMShipxSAPIntegrator::DispatchRequest
  attr_reader :lr

  def initialize(lr)
    @lr = lr
  end

  def message
    return nil unless lr.present?
    ci_list = lr.consignment_invoice.order(:delivery_order_number)
    return nil unless ci_list.present? && ci_list.map(&:delivery_order_number).map(&:presence).compact.present?
    sp_name = lr.outsourced_service_provider_name.presence || lr.service_provider_name
    lr_date = format_date(lr.lr_date)
    service = lr.provided_service_name

    _message = Nokogiri::XML::Builder.new do |xml|
                xml.consignment(:number => lr.number, "lr-date" => lr_date, "service-provider-name" => sp_name, "service-option-name" => service) do
                  xml.send("delivery-orders") do  
                    ci_list.each do |ci|
                      next if ci.delivery_order_number.blank?
                      xml.send("delivery-order", {"delivery-number" => ci.delivery_order_number, "invoice-number" => ci.invoice_number})
                    end
                  end
                end
               end.doc.root

    Rails.logger.info "M&M SAP: LR dispatch: send: #{Time.current} #{lr.id} #{lr.number} #{_message}"
    _message
  end

  def format_date(date)
    return "" unless date.present? && date.respond_to?(:strftime)
    date.strftime("%Y-%m-%d")
  end
end

class MNMShipxSAPIntegrator::DispatchResponse
  SUCCESS_MESSAGE = "LR details updated"
  FAILURE_MESSSAGE = "LR details failed"
  attr_reader :message, :hash, :response_body

  def initialize(resp)
    @response_body = resp.respond_to?(:body) && resp.body.presence || {}
    @hash = response_body[MNMShipxSAPIntegrator.dispatch_response].presence || {}
    @message = hash[:message].presence || ""
    Rails.logger.info "M&M SAP: LR dispatch: receive: #{Time.current} #{self.to_s}"
  end

  def invalid?
    unknown_response? || error_response?
  end

  def error_message
    case
    when unknown_response? then "Unknown Response"
    when error_response? then "LR update failed: #{summarized_error}"
    else "Unknown error"
    end
  end

  def to_s
    response_body.inspect
  end

  private
  def unknown_response?
    ![SUCCESS_MESSAGE, FAILURE_MESSSAGE].include?(message)
  end

  def error_response?
    message == FAILURE_MESSSAGE
  end

  def summarized_error
    dos = hash[:do_header]
    dos = [dos] if !dos.is_a?(Array)
    dos.map { |h| "#{h[:do_number]}(#{h[:message]})" }.join(", ")
  end

end

class MNMShipxSAPIntegrator::ErrorHandler
  attr_reader :fault

  def initialize(fault)
    @fault = fault
    log
  end

  def log
    Rails.logger.error(fault.backtrace)
    Rails.logger.error "M&M SAP: LR dispatch: error: #{Time.current} #{code} #{fault}"
  end

  def soap_fault?
    fault.is_a?(Savon::SOAPFault)
  end

  def code
    soap_fault? ? fault.http.code : "non-SOAP"
  end
end
