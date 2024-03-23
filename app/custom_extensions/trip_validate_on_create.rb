class TripValidateOnCreate                                                                                                                                                      
  #<Extension id: 25, extension_point: "validate_manifest_on_create", role: "service_provider", company_id: 6600, class_name: "TripValidateOnCreate", method_name: "validate_on_create", creator_id: nil, updater_id: nil, created_at: "2021-09-30 09:01:27", updated_at: "2021-10-01 09:24:19">

  def validate_on_create(params)
    manifest, user = [params[:manifest], params[:user]]
    if user.employed_by&.id == 6600 && manifest&.line_haul? && manifest.procurement_type.blank?
      manifest.errors.add(:base, "Mandatory field 'Trip Type' is not selected.")
    end
  end
end

