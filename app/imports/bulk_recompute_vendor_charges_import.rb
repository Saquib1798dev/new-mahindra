class BulkRecomputeVendorChargesImport < BaseImport
  FIELDS = { 'numbers'                    => {:title=> 'Numbers',:mandatory=>true,:primary=>true},
             'current_user_id'            => {modifier: proc{|i,x,v| i.file_upload_user_id}},
             'service_provider_id'        => {modifier: proc{|i,x,v| i.service_provider&.id}},
             'type'                       => {:title => 'Type', :mandatory=> true}

           }

  CONFIG = { model:                  TransportOrder, 
             type:                   :transaction, 
             dbaction:               :update,
             custom_update_action:   :bulk_recompute_vendor_charges
             }


  def bulk_recompute_vendor_charges(primary_hash, data_object, live_run)
    attrs, error = data_object[:header].except(:missing_value_fields).with_indifferent_access, nil
    service_provider = Company.find_by_id(attrs[:service_provider_id])
    shipper_id = current_company.id
    type = attrs[:type]
    number = attrs[:numbers]

    types = ["LR", "AVO", "SSO", "VEHICLE", "ATTACHEDVEHICLEORDER", "ATTACHEDVEHICLE", "SUPPLEMENTARYSERVICEORDER", "CHALLAN"]
    raise APIError.new(message: "Please enter valid type to recompute vendor charges", status: APIError::RecordInvalid) unless types.include?(type.upcase)

    recomputable_tos = service_provider.get_recomputable_tos(type, number, shipper_id, service_provider&.id, "VENDOR")

    raise APIError.new(message: "Please enter valid number to recompute vendor charges", status: APIError::RecordInvalid) unless recomputable_tos.present?

    recomputable_tos.each do |to|
      TransportOrder.transaction do
        validate_for_bulk_recompute_vendor_charge(to)
        to&.compute_rate_and_save
      end
    end

  end

  def current_user
    return nil unless file_upload_user_id.present?
    @current_user ||= User.find_by_id(file_upload_user_id)
  end

  def current_company
    @current_company ||= current_user.try(:company)
  end

  private

  def validate_for_bulk_recompute_vendor_charge(to=nil)
    errors = []
    errors << 'Please Enter a Valid Number to Recompute' unless to.present?

    if to.present?
      errors << "Invoice is already submitted for the record" unless to.edit_charge?
      # errors << 'Could not update  without Contract' if to.try(:contract_id).blank?
    end

    raise APIError.new(message: errors.join(", "), status: APIError::RecordInvalid) if errors.count > 0

  end

end