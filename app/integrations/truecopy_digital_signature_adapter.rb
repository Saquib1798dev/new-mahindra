class TruecopyDigitalSignatureAdapter

  class << self
    def digital_signature_params
      @digital_signature_params ||= defined?(DIGITAL_SIGNATURE_PARAMS) && DIGITAL_SIGNATURE_PARAMS.try(:[], :truecopy) || {}
    end
    
    def digital_signature_params_for(company_id)
      company_id.present? && digital_signature_params[company_id.to_s.to_sym] || digital_signature_params[:default].presence || {}
    end
  end
  
  def initialize(company)
    @company = company
  end
  
  def sign_pdf(inputF, _additional_info = {})
  inputfile = inputF.to_s
  base64 = convert_base64_for_pdf(inputfile)
  number, document_type = extract_signature_details(_additional_info)
  
  #=======================================
  # Parameter Description
  #=======================================
  # pfxid( pfxid with which the file was registered - Given by company)
  # pfxpwd(pfx password)
  # checksum =  api_key + timestamp
  # documentType(template type)
  # uuid = Unique online UUID generator
  # signer (dentifier of the signer account that is being used to sign - Given by company)
  # file (base64 file)

    url = get_url
    timestamp = get_timestamp_param
    payload = {pfxid: get_pfxid_param, pfxpwd: get_pfxpwd_param, timestamp: timestamp, cs: get_checksum_param(timestamp), signloc: get_singer_location, uuid: generate_uuid, signer: get_singer , uploadfile: base64 }

    Rails.logger.info "Truecopy: sending for signature: #{Time.current}"
    res = HttpSender.new(url).post_json(payload.to_json)
    Rails.logger.info "Truecopy: responde from signature: #{Time.current}  #{res&.code == '200'?  'success' : 'failed'}"

    raise ShipxException.new("#{res&.body}", self) unless res&.code == '200' 
    outputF = String.new(inputfile).insert(inputfile.rindex('.'), '_signed')
    File.open(outputF, 'wb') {|f| f.puts(res.body)} 
    outputF
  end

  def convert_base64_for_pdf(pdf)
    file = open(pdf)
    base_64 = Base64.strict_encode64(file.read)
    base_64
  end

  def can_digitally_sign?(invoice_doc_type)
    digitally_sign = TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:sign_document]
    unless digitally_sign.present?
      Rails.logger.warn('No value specified for digital signature sign document')
    end
    document_types = TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:document_types]
    digitally_sign && document_types.include?(invoice_doc_type)
  end

  def document_types
    document_types = TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:document_types]
    unless document_types.present?
      Rails.logger.warn('No document type specified for digital signature')
    end
    document_types
  end

  def get_url 
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:url]
  end

  def get_pfxid_param
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:pfxid]
  end

  def get_pfxpwd_param
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:pfxpwd]
  end

  def get_timestamp_param
    Time.now.strftime('%d%m%Y%H:%M:%S')
  end
 
  def get_checksum_param(timestamp)
    api_key = TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:api_key]
    OpenSSL::Digest::SHA256.hexdigest(api_key + timestamp)
  end

  def get_singer_location
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:signloc]
  end

  def generate_uuid
    SecureRandom.uuid
  end

  def get_singer
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:signer]
  end

  def template_from_config
    TruecopyDigitalSignatureAdapter.digital_signature_params_for(@company&.id)[:template]
  end

  def extract_signature_details(additional_info)
    additional_info = {} if additional_info.blank?
    number = additional_info[:reference].presence || 'Ref Number'
    document_type = template_from_config.presence || additional_info[:document_type].presence || 'INVOICE'
    [number, document_type]
  end
end