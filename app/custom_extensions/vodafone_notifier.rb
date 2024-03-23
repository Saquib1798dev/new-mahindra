class VodafoneNotifier

  def vodafone_params
    return @vodafone_params if @vodafone_params
    begin
      _params = YAML.load_file('app/custom_extensions/vodafone_params.yml')
    rescue 
      puts("########## Unable to load vodafone config")
      Rails.logger.info("########## Unable to load vodafone config")
      _params = Hash.new
    end
    @vodafone_params = _params[:vodafone]
    Rails.logger.warn("VODAFONE: No url specified") unless @vodafone_params.present?
    @vodafone_params
  end

  def get_url(ch)
    get_url = vodafone_params[:get_url]
    Rails.logger.warn("VODAFONE: No url specified for created") unless get_url.present?
    @get_url ||= (get_url + ch.try(:vehicle_number).to_s)
  end

  def valid_shipper_codes
     ["Vodafone", "V0075A"]
  end

  def notify_created(event)
    ch = event.eventable
    if ch.present? && ch.requestable.is_a?(Manifest)
       code = Shipper.find_by_id(ch.requestable.shipper_id).try(:code)
       transmit_data(ch) if valid_shipper_codes.include?(code)
    end
  end

  def transmit_data(ch)
    return if get_url(ch).blank?

    Rails.logger.info "VODAFONE: Sending Challan Created: #{Time.current}, ChallanID - #{ch.try(:id)}"
    res = HttpSender.new(get_url(ch), skip_ssl_verify=true).get
    Rails.logger.info "VODAFONE: Input: #{Time.current} #{res.try(:code)} #{res.try(:body)}"

    if !res.present? || res.try(:code).to_s.strip != '200'
      raise ShipxException.new("VODAFONE: Cannot login to error message: #{res.message}", self)
    else
      req = ch.requestable
      update_requestable(res, req) if req.is_a?(Manifest)
    end
  end

  def update_requestable(res, manifest)
    return if res.blank? || manifest.blank? || !manifest.is_a?(Manifest)
    data = JSON.parse(res.body)
    data = data.presence && data["message"].presence && data["message"]["data"].presence && data["message"]["data"]["result"].presence
    vehicle_inspection_id = data.presence && data.last["vehicle_inspection_id"].presence
    raise ShipxException.new("VODAFONE: Inspection Id is blank: #{res.message}", self) if vehicle_inspection_id.blank?
    if manifest.reference_number != vehicle_inspection_id
      raise ShipxException.new("VODAFONE: Unable to update Trip: #{res.message}", self) if !manifest.update_attributes({reference_number: vehicle_inspection_id}) 
    end
  end

  def raise_exception?
    @http_status != "200" || !success?
  end
end
