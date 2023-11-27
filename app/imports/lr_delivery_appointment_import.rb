class LrDeliveryAppointmentImport < BaseImport
  FIELDS = { 'number'          	      => {title: 'LRNumber', :mandatory => true},
             'appointment_slot_date'     => {title: 'Slot Date',:mandatory => true, type: :date, submodel: 'transport_order_extension',modifier: proc{|i,x,v| i.get_slot_date(v)} },
             'appointment_slot_name'     => {title: 'Slot Name',:mandatory => true},
             'appointment_slot_company_code'  => {title: 'Slot Company Code'},
             'notes'                     => {title: 'Notes'}
        }

  CONFIG = { model:                  TransportOrder, 
             type:                   :transaction, 
             dynamic_fields:         false,
             dbaction:               :update,
             custom_update_action:   :upload_appointment_slot
           }

  def upload_appointment_slot(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    company = creator_company
     to = company&.find_deliverable_consignment_by_number(attrs['number']) if attrs['number'].present?
    _to = to&.master_lr 
    _to = to if _to.blank?
    raise APIError.new(message: "Invalid Lr Number", status: APIError::RecordNotFound) unless _to.present?
    raise APIError.new(message: "Lr already Delivered", status: APIError::RecordNotFound) if _to.delivered?
    raise APIError.new(message: "Unable to update Delivery Appointment Slot", status: APIError::RecordInvalid) unless _to.try(:can_book_appoint_for_delivery?) 
    appointment_slot_id = get_slot_id(attrs, _to)
    _to.update_delivery_slot!({appointment_slot_date: attrs['appointment_slot_date'], appointment_slot_id: appointment_slot_id.to_i}, {notes: attrs[:notes]}, false)
  end

  def get_slot_id(attrs,lr)
    return nil unless lr.present?
    shipper = lr&.shipper
    consignee = lr&.consignee_company
    service_provider = lr&.service_provider
    provided_service_option = lr.provided_service_option
    company_ids = [consignee, shipper, service_provider]

    if attrs['appointment_slot_company_code'].present?
      given_slot_companies = Company.where(code: attrs['appointment_slot_company_code'])
      company_ids = [consignee, shipper, service_provider] & given_slot_companies 
      raise APIError.new(message: "Invalid Slot Company Code", status: APIError::RecordInvalid) if company_ids.blank?
    end

    slots = AppointmentSlot.get_appointment_slots_for(company_ids, provided_service_option)
    raise APIError.new(message: "No active appointment slots", status: APIError::RecordInvalid) unless slots.present?

    given_date = TranstechHelper.notify_date_without_time(attrs['appointment_slot_date'].to_date) 
    given_slot_name = attrs['appointment_slot_name'].to_s.downcase
    selected_slot = slots.flatten.detect{ |h| h[:date] == given_date && h[:name].to_s.downcase == given_slot_name}

    raise APIError.new(message: "Invalid Slot Name/Date", status: APIError::RecordInvalid) unless selected_slot.present?
    selected_slot[:id] if selected_slot.present?
  end

  def get_slot_date(attrs)
    return nil if attrs['appointment_slot_date'].blank?
    TranstechHelper.notify_date_without_time(attrs['appointment_slot_date'].to_date) rescue nil
  end

end