# Emudhra Digital Signature Adapter Classes and Methods
class EmudhraDigitalSignatureAdapter
  class << self
    def digital_signature_params
      @digital_signature_params ||= defined?(DIGITAL_SIGNATURE_PARAMS) && DIGITAL_SIGNATURE_PARAMS.try(:[], :emudhra) || {}
    end

    def digital_signature_params_for(company_id)
      company_id.present? && digital_signature_params[company_id.to_s.to_sym] || digital_signature_params[:default].presence || {}
    end
  end # class methods

  def initialize(company)
    @company = company
    wsdl = emudhra_wsdl_attribute
    @soap_client = Savon.client(wsdl: wsdl) if wsdl.present?
  end

  # additional_info has with keys: [:user,:referece :document_type]
  def sign_pdf(inputF, _additional_info = {})
    raise ShipxException.new('WSDL configuration is missing or incorrect', self) if @soap_client.blank?

    inputfile = inputF.to_s
    base_64 = convert_base64_for_pdf(inputfile)

    signed_id, number, document_type = extract_signature_details(_additional_info)

    #=======================================
    # Parameter Description
    #=======================================
    # signatoryID(This  will  be  the  unique  identifier)
    # pdfData(PDF document data to be passed in base64 encoded format)
    # invoiceNo(The invoice no or any transaction no of the document that is going to be signed)
    # documentType(template type)
    # reason(true/false)
    # location(true/false)
    payload = { arg0: signed_id, arg1: base_64, arg2: number, arg3: document_type, arg4: get_emudhra_loction_param, arg5: get_emudhra_reason_param }

    Rails.logger.info "eMudhra: sending for signature: #{Time.current} payload: #{payload.remove(:arg1)}"
    response = @soap_client.call(sign_method, message: payload)
    Rails.logger.info "eMudhra: responde from signature: #{Time.current} success: #{response&.success?} res_body: #{response&.body.to_s[0...1000]}"

    signed_pdf_64 = validate_and_extract_signed_pdf(response)

    outputF = String.new(inputfile).insert(inputfile.rindex('.'), '_signed')
    File.binwrite(outputF, decode_base64_to_pdf(signed_pdf_64))
    outputF
  end

  def convert_base64_for_pdf(pdf)
    file = open(pdf)
    base_64 = Base64.encode64(file.read)
    base_64
  end

  def decode_base64_to_pdf(encode)
    Base64.decode64(encode)
  end

  def can_digitally_sign?(invoice_doc_type)
    digitally_sign = EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:sign_document]
    unless digitally_sign.present?
      Rails.logger.warn('No value specified for digital signature sign document')
    end
    document_types = EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:document_types]
    digitally_sign && document_types.include?(invoice_doc_type)
  end

  def document_types
    document_types = EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:document_types]
    unless document_types.present?
      Rails.logger.warn('No document type specified for digital signature')
    end
    document_types
  end

  def emudhra_wsdl_attribute
    wsdl = EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:wsdl]
    wsdl
  end

  def get_emudhra_loction_param
    EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:location] || false
  end

  def get_emudhra_reason_param
    EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:reason] || false
  end

  def template_from_config
    EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:template]
  end

  def signatory_from_config
    EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:signatory]
  end

  def sign_method
    EmudhraDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:sign_method] || :sign
  end

  def response_key
    (sign_method.to_s + "_response").to_sym
  end

  def parse_response(resp_str)
  end

  def validate_and_extract_signed_pdf(response)
    return_string = response.body[response_key].try(:[], :return) if response&.success? && response.body.present?
    raise ShipxException.new('Blank/Error response from Emudhra Service', self) unless return_string.present?

    pattern = sign_method == :sign ? /^([^~]+)~()(.+)$/ : /^([^~]+)~([^~]+)~(.+)$/ # difference in return string between default emudhra and hosted
    code, signed_pdf = [$2.to_s.upcase, $3.to_s] if return_string.match(pattern)
    code = "SUCCESS" if code.blank? && signed_pdf.present? && !signed_pdf.match(/^failure/i) #to handle default emudhra condition

    raise ShipxException.new('Error response from Emudhra service', self) unless code == "SUCCESS" && signed_pdf.present?

    signed_pdf
  end

  def valid_response?(response)
    response.present? && response.body.present? && response.body[response_key].present? && response.body[response_key][:return].present?
  end

  def extract_signature_details(additional_info)
    additional_info = {} if additional_info.blank?
    signed_id = signatory_from_config.presence || additional_info[:signatory].presence || 5
    number = additional_info[:reference].presence || 'Ref Number'
    document_type = template_from_config.presence || additional_info[:document_type].presence || 'INVOICE'
    [signed_id, number, document_type]
  end
end
