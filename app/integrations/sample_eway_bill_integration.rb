class SampleEwayBillIntegration 
  class << self
    def eway_params
      @eway_params ||= defined?(EWAY_BILL_GSP_INTEGRATION_PARAMS) && EWAY_BILL_GSP_INTEGRATION_PARAMS.try(:[], :sample)
    end

    def eway_params_for(company_id)
      company_id.present? && eway_params[company_id.to_s.to_sym] || eway_params
    end

    def validation_url(company_id)
      validation_url = eway_params_for(company_id)[:validation_url]
      Rails.logger.warn("No URL specified for eway validation") unless validation_url.present?
      validation_url
    end

    def extension_url(company_id)
      extension_url = eway_params_for(company_id)[:extension_url]
      Rails.logger.warn("WARN: No URL specified for eway extension")
      extension_url
    end

    def part_a_url(company_id)
      part_a_url = eway_params_for(company_id)[:part_a_url]
      Rails.logger.warn("No URL specified for eway PART A") unless part_a_url.present?
      part_a_url
    end

    def part_b_url(company_id)
      part_b_url = eway_params_for(company_id)[:part_b_url]
      Rails.logger.warn("No URL specified for eway PART B") unless part_b_url.present?
      part_b_url
    end

    def authorized_username(company_id)
      eway_params_for(company_id)[:username]
    end

    def authorized_password(company_id)
      eway_params_for(company_id)[:password]
    end

    def skip_ssl_validation(company_id)
      eway_params_for(company_id)[:skip_ssl_validation].nil? ? true : eway_params(company_id)[:skip_ssl_validation].present?
    end
  end

  def validate(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    Validate.new(eway_api_rec).send_request
  end

  def extend_validity(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    ExtendValidity.new(eway_api_rec).send_request
  end

  def register_part_a(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    PartB.new(eway_api_rec).send_request
  end

  def register_part_b(eway_api_rec)
    return nil if eway_api_rec.blank? || eway_api_rec.do_not_process?
    PartB.new(eway_api_rec).send_request
  end
end

class SampleEwayBillIntegration::Validate

  attr_accessor :eway_api
  
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    #TODO generate XML and send req and receive response

    response_obj = OpenStruct.new(eway_api_id: eway_api.id,
                                  status:      EwayApi::EWAY_REQ_VERIFIED,
                                  expiry_date: Time.now+10.days,
                                  response:    "{data: {success: 'true', msg: 'validated_successfully'}}",
                                  is_success:  true)
    response_obj
  end

  def shipx_customer_id
    eway_api.lr.try(:shipx_customer).try(:id) 
  end
end

class SampleEwayBillIntegration::ExtendValidity

  attr_accessor :eway_api
  
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    #TODO generate XML and send req and receive response

    response_obj = OpenStruct.new(eway_api_id: eway_api.id,
                                  status:      EwayApi::EWAY_REQ_VERIFIED,
                                  expiry_date: Time.now+10.days,
                                  response:    "{data: {success: 'true', msg: 'validity_extended'}}",
                                  is_success:  true)
    response_obj
  end

  def shipx_customer_id
    eway_api.lr.try(:shipx_customer).try(:id) 
  end
end

class SampleEwayBillIntegration::PartA

  attr_accessor :eway_api
  
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    #TODO generate XML and send req and receive response

    response_obj = OpenStruct.new(eway_api_id: eway_api.id,
                                  status:      EwayApi::EWAY_REQ_VERIFIED,
                                  expiry_date: Time.now+10.days,
                                  response:    "{data: {success: 'true', msg: 'part_a_done'}}",
                                  is_success:  true)
    response_obj
  end

  def shipx_customer_id
    eway_api.lr.try(:shipx_customer).try(:id) 
  end
end

class SampleEwayBillIntegration::PartB

  attr_accessor :eway_api
  
  def initialize(eway_api)
    @eway_api = eway_api
  end

  def send_request
    #TODO generate XML and send req and receive response

    response_obj = OpenStruct.new(eway_api_id: eway_api.id,
                                  status:      EwayApi::EWAY_REQ_VERIFIED,
                                  expiry_date: Time.now+10.days,
                                  response:    "{data: {success: 'true', msg: 'part_b_done'}}",
                                  is_success:  true)
    response_obj
  end

  def shipx_customer_id
    eway_api.lr.try(:shipx_customer).try(:id) 
  end
end

