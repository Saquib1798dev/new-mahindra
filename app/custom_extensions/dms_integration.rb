class DmsIntegration
  attr_accessor :lr, :event

  def dms_integration_params
    return @dms_integration_params if @dms_integration_params
    begin
      _params = YAML.load_file('app/custom_extensions/dms_integration_params.yml')
    rescue
      puts("########## Unable to load dms integration config")
      Rails.logger.info("########## Unable to load dms integration config")
      _params = Hash.new
    end
    @dms_integration_params = _params[:dms]
    Rails.logger.warn("DMS: No url specified") unless @dms_integration_params.present?
    @dms_integration_params
  end

  def url
    @url ||= dms_integration_params[:url]
    Rails.logger.warn("DMS: No url specified for created") unless @url.present?
    @url
  end

  def notify_dms(event)
    Rails.logger.info "dmschecking: #{event.event_type}"
    @event = event.presence
    @lr = @event.try(:eventable)
    #return if @lr.events.where("description like ?", "DMS trigger 2 passed").present?
    raise APIError.new(message: "Invalid Lr", status: APIError::RecordInvalid, code: "API00002") unless @lr.present?
    return if @lr.canceled? || @lr.events.where("description like ?", "DMS trigger 2 passed").present?
    @lr.consignment_invoice.each do |ci|
      if SidekiqWorker.is_worker_active?(ConsignmentInvoiceNotificationWorker)
        Rails.logger.info("ConsignmentInvoiceNotificationWorker: notifying CI #{ci.id} via Sidekiq")
        ConsignmentInvoiceNotificationWorker.perform_async(ci.id, @event.event_type)
      else
        Rails.logger.info("DmsIntegration: fallback to DelayedJob for CI #{ci.id}")
        DmsIntegration.new.send_later(:notify_ci, ci, @event.event_type)
      end
    end
    

    if @event.event_type ==  Event::DISPATCHED
      generate_general_event("DMS trigger 1 passed")
    else
      generate_general_event("DMS trigger 2 passed")
    end
  end

  def notify_ci(ci,event_type)
    res = HttpSender.new(url).post_json(json(ci))
    raise ShipxException.new("Unable to get details", self) if res.blank?
    response_hash = JSON.parse(res.body.presence || "{}").to_h
    data = ci.additional_ref.try(:data).presence || {}
    if event_type == Event::DISPATCHED
      data["dt1_status"] = response_hash["IsSuccessful"] == "0" ? "failed: #{response_hash["message"]}" : "success : #{response_hash["message"]}"
    else
      data["dt2_status"] = response_hash["IsSuccessful"] == "0" ? "failed: #{response_hash["message"]}" : "success : #{response_hash["message"]}"
    end
    if ci.additional_ref.present?
      ci.additional_ref.update_attributes({data: data})
    else
      ref = ci.build_additional_ref({data: data})
      ref.save
    end
    Rails.logger.info "DMS Info: #{json(ci)} Response: #{response_hash}"
    raise ShipxException.new("Invalid details", self) if response_hash["IsSuccessful"] == "0"
    Rails.logger.info "Info: #{response_hash["message"]}"
  end

  private
  def json(ci)
    builder = { invoiceNo: ci.try(:delivery_order_number).to_s.strip, vin: inventory_reference(ci).to_s.strip,
                eWayBillDate: @lr.try(:dispatch_date).present? ? @lr.try(:dispatch_date).strftime("%d/%m/%Y %H:%M:%S") : "",
                expectdDelvDate: @lr.try(:original_eta).present? ? @lr.try(:original_eta).strftime("%d/%m/%Y %H:%M:%S") : "",
                geoFencDate: geo_fenc_Date.present? ? geo_fenc_Date.strftime("%d/%m/%Y %H:%M:%S") : ""}
    builder.to_json
  end

  def inventory_reference(ci)
    @inventory_reference ||= @lr.try(:lr_contents).where(lr_id: @lr.try(:id), delivery_order_number: ci.try(:delivery_order_number)).last.try(:inventory_reference)
  end

  def geo_fenc_Date
    @event.try(:occurred_at) unless @event.event_type == Event::DISPATCHED
  end

  def generate_general_event(consent)
    @lr.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(@lr.class.name, Event::GENERAL).try(:id),
                       :occurred_at => Time.current,
                       :description => consent,
                       :creator_id => @lr.try(:creator_id)
                      )
  end

end

