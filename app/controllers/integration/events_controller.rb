class Integration::EventsController < Integration::IntegrationsController
  before_filter :authenticate_api_user
  before_filter :validate_eventable_params

  VALID_EVENTABLE = ['lr', 'consignment', 'transport_order','trip', 'manifest', 'invoice']
  VALID_EVENTS    = [Event::RECEIVED_BY_CONSIGNEE, Event::REACHED_DESTINATION, Event::GENERAL]

  def create
    
    build_event_by(params[:event])
    
    if @event.present? && @eventable.save
      render_response(@event.to_xml(:only=>{}, :methods=> [:id, :event_type, :description], :root=>'event'))
    else
      _errors = (@event.try(:errors).to_a.presence || @eventable.try(:errors).to_a.presence || ["Unable to create event"]).join(', ')
      exception_message(_errors)
    end
  end

 private

  def validate_eventable_params
    event_params = params[:event].presence || {}
    exception_message("Invalid Event") if event_params.blank?
    exception_message("Blank/Invalid Eventable Type") if event_params[:eventable_type].blank? || !VALID_EVENTABLE.include?(event_params[:eventable_type].try(:downcase))
    get_eventable(event_params, params[:mobile_number])
    exception_message("Invalid Eventable") if @eventable.blank?
  end

  def build_event_by(attrs)
    return if @eventable.blank?
    
    event_master_record = get_valid_event_master_records.detect{|em| Event.humanized_for_drop_down(em.try(:name)).try(:downcase) == attrs[:event_type].try(:downcase)}
    exception_message("Invalid Event Type") if event_master_record.blank?
    exception_message("Event Location/ Facility Details Mandatory") if attrs[:event_location].blank? && attrs[:event_location_facility_code].blank?
    if attrs[:event_location].blank?
      location_type, event_location_facility_id = 'event_facility', get_valid_event_location_facility(attrs)
    else
      location_type, event_location_facility_id = 'city', nil
    end
    if @eventable.is_a?(Lr) && current_company.is_a?(ServiceProvider) 
      if @eventable.outsourced_from_lr.present?
        eventables = [@eventable.outsourced_from_lr, @eventable]
      elsif @eventable.requestable.is_a?(Lr)
        eventables = [@eventable.requestable, @eventable]
      end
    end
    eventables = [@eventable] if eventables.blank?
    event_attrs = {event_type: event_master_record.try(:name), occurred_at: attrs[:occurred_at].try(:to_datetime) || Time.now,
                                  event_location: attrs[:event_location],
                                  event_master_record_id: event_master_record.try(:id), :description => attrs[:description],
                                  creator_id: current_user.try(:id),
                                  reported_by: attrs[:reported_by].presence || current_user.try(:name), temperature: attrs[:temperature],
                                  lat: attrs[:lat], lng: attrs[:lng],
                                  event_location_facility_id: event_location_facility_id, location_type: location_type}
    eventables.flatten.uniq.each do |tr|   
      @event = tr.events.new(event_attrs)
      eventable_assign_attributes(attrs[:additional_attributes], tr)
      @event.save
    end
  end

  def eventable_assign_attributes(attrs, _eventable=nil)
    if attrs.present? && @event.try(:event_type) == Event::RECEIVED_BY_CONSIGNEE && @eventable.is_a?(Lr)
      (_eventable.presence || @eventable).create_or_update_transport_order_extension!(delivery_ref1: attrs[:delivery_ref1], delivery_ref1_type: attrs[:delivery_ref1_type],
                                                             delivery_ref2: attrs[:delivery_ref2], delivery_ref2_type: attrs[:delivery_ref2_type])
    end
  end

  def get_valid_event_master_records
    return nil if @eventable.blank?
    
    event_master_records = @eventable.respond_to?(:selectable_event_types) ?
                             @eventable.selectable_event_types :
                             EventMasterRecord.selectable_by_type(@eventable.class.name)
    event_master_records.select { |em| current_user.subscribed_creatable_event_types?(em.entity_type, em.name) && VALID_EVENTS.include?(em.name)}
  end

  def get_valid_event_location_facility(attrs)
    #event_location_facility_id = Event.event_location_facility_list(@eventable, @current_user, event_type) Maxin said to allow all location currently later will decide
    company_code, facility_code = attrs[:event_location_facility_company_code], attrs[:event_location_facility_code]
    company_code = @current_company.id if [@current_company.code, @current_company.id.to_s].include?(company_code)
    facility = Facility.joins(:company).where("(companies.id = ? OR companies.code = ?) AND (facilities.id = ? OR facilities.code = ?)", company_code, company_code, facility_code, facility_code).last
    exception_message("Invalid Event Facility") if facility.blank?
    facility.id
  end

  def get_eventable(attrs, mobile_number=nil)
    eventable_type = attrs[:eventable_type].try(:downcase)
    eventable_id, eventable_number = attrs[:eventable_id].presence.try(:to_i), attrs[:eventable_number].to_s
    return if eventable_type.blank? || (eventable_id.blank? && eventable_number.blank?)

    @eventable = case eventable_type
    when 'lr', 'consignment' then get_lr(eventable_id, eventable_number, mobile_number)
    when 'trip', 'manifest' then get_manifest(eventable_id, eventable_number)
    when 'invoice' then get_invoice(eventable_id, eventable_number)
    end
  end

  def get_lr(id, number, mobile_number=nil)
    if mobile_number.present?
      lr = get_driver_and_consignment_details(TranstechHelper.normalize_phone(mobile_number), id.to_i, number)
    else
      query = current_company.lrs.where("state != (?)", Lr::CANCELED)
      query = query.where(id: id) if id.present?
      query = query.where(number: number) if id.blank? && number.present?
      lr = query.size == 1 ? query.last : nil
    end
    lr = current_user.find_deliverable_consignment_by_id(id) if lr.blank? && id.present?
    lr = current_user.find_deliverable_consignment_by_number(number) if lr.blank? && id.blank? && number.present?
    lr
  end

  def get_manifest(id, number)
      query = current_company.manifests.where(status: Manifest::ACTIVE)
      query = query.where(id: id) if id.present?
      query = query.where(number: number) if id.blank? && number.present?
      query.size == 1 ? query.last : nil
  end

  def get_invoice(id, number)
    query = current_company.customer_invoices
    query = query.where(id: id) if id.present?
    query = query.where(number: number) if id.blank? && number.present?
    query = query.all

    if query.blank?
      query = current_company.vendor_invoices
      query = query.where(id: id) if id.present?
      query = query.where(number: number) if id.blank? && number.present?
      query = query.all
    end

    query.size == 1 ? query.last : nil
  end

  def exception_message(message)
    raise APIError.new(message: message, status: APIError::RecordInvalid, code: "API00015")
  end

end
