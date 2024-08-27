class PartLoadTrackingImport < BaseImport
  FIELDS = { 'service_provider_name'    => {title: 'Service Provider Name'},
            #  'service_provider_id'      => {title: 'Service Provider Code', modifier: proc{|i,x,v| i.get_service_provider_id(x, v['service_provider_name'])}},
             'tracking_mobile_number'   => {title: 'Tracking Mobile Number'},
             'lr_number'                => {title: 'Shipment Number', mandatory: true},
             'unloaded'                 => {title: 'Unloaded', modifier: proc{|i,x,v| i.get_unloaded_status(x)}}
           }

  CONFIG = { model:         TransportOrderExtension, 
             type:          :transaction,    
	           custom_update_action: :update_tracking_mobile_number
           }


  def get_service_provider_id(id_or_code, name)
    from_file = id_or_code.present? || name.present? 
    return @service_provider_id.presence || @service_provider.try(:id) if (@service_provider.present? || @service_provider_id.present?) && !from_file
    return creator_company_id if !from_file
    creator_company.get_vendor_id_for(sanitize_xlsx_str(id_or_code), name, true)
  end

  def get_unloaded_status(val)
    val == true || val.to_s.downcase.in?("y", "yes")
  end

  def update_tracking_mobile_number(primary_hash, data_object, live_run)
    attrs = data_object[:header].except(:missing_value_fields).with_indifferent_access
    ba_company = Company.find_by_id(attrs[:service_provider_id])
    raise APIError.new(message: "Unknown BA", status: APIError::RecordInvalid) if ba_company.blank?
    lr = ba_company.find_deliverable_consignment_by_number(attrs["lr_number"])
    lr = lr.present? ? (lr.can_track_ptl_lr? ? lr.requestable : (lr.can_track_ptl_lr?(true) ? lr : nil)) : nil
    raise APIError.new(message: "Invalid Lr", status: APIError::RecordInvalid) if lr.blank?
    mobile_number = attrs[:unloaded] ? nil : attrs[:tracking_mobile_number]
    raise APIError.new(message: "Invalid Mobile Number", status: APIError::RecordInvalid) if mobile_number.present? && !TranstechHelper.valid_mobile_number?(mobile_number)
    mobile_number = TranstechHelper.normalize_phone(TranstechHelper.sanitize_xlsx_str(mobile_number))
    lr.transport_order_extension.update_attributes(driver_mobile_number: mobile_number, updater_id: file_upload_user_id)
  end

end
