class ExotelCallIntegration
	attr_reader :company

  class << self
    def call_params
      @call_params ||= defined?(CALL_INTEGRATION_PARAMS) && CALL_INTEGRATION_PARAMS.try(:[], :exotel) || {}
    end

    def url
      url = call_params[:url]
      Rails.logger.warn("No url specified for exotel") unless url.present?
      url
    end

    def caller_id
    	caller_id = call_params[:caller_id]
    	Rails.logger.warn("No caller id specified for exotel") unless caller_id.present?
      caller_id
    end

    def skip_ssl_validation
      call_params[:skip_ssl_validation].nil? ? true : call_params[:skip_ssl_validation].present?
    end
  end

  def initialize(company)
    @company = company
    raise ShipxException.new("Exotel: Invalid Configuration", self) if ExotelCallIntegration.caller_id.blank? || ExotelCallIntegration.url.blank?
  end

  def connect_call(from_user, driver_no)
  	_from, _to = get_from_and_to(from_user, driver_no)
  	res = HttpSender.new(ExotelCallIntegration.url, ExotelCallIntegration.skip_ssl_validation).post_form({'From' => _from, 'To' => _to, "CallerId" => ExotelCallIntegration.caller_id})
		Rails.logger.info "Exotel: #{Time.current} #{_from} #{_to} #{res.try(:code)} #{res.try(:body)}"
		raise ShipxException.new("Exotel: Unable to connect", self) if res.blank? || raise_exception?(res)
  end

  def get_from_and_to(from_user, driver_no)
  	_from, _to = from_user.try(:landline_number), driver_no

  	raise ShipxException.new("Exotel: From number is Blank for exotel", self) if _from.blank?
  	raise ShipxException.new("Exotel: To number is Blank for exotel", self) if _to.blank?
  	raise ShipxException.new("Exotel: From number is Invalid for exotel", self) unless Phonelib.valid?(_from)
  	raise ShipxException.new("Exotel: To number is Invalid for exotel", self) unless Phonelib.valid?(_to)
  	return [_from, _to]
  end

  def raise_exception?(res)
  	!["200", "201"].include?(res.try(:code).try(:to_s).try(:strip)) || res.try(:body).blank?
  end
end