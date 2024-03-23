class ChangeConsigneeForLr
  def getting_delear_info(params)
    lr = params[:lr]
    facility_code = lr.try(:ref2)
    current_user = params[:user]
    return unless facility_code.present?
    facility = Facility.where(code: facility_code).first
    return unless facility.present?
    additional_ref = lr.additional_ref
    additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
    update_data(additional_ref, facility, current_user)
  end

  def on_update_of_additional_ref(params)
    additional_ref = params[:additonal_ref]
    return unless (additional_ref.changes.try(:[],"data").try(:first).present? &&
                   additional_ref.changes.try(:[],"data").try(:map){|l| l["actual_consignee_facility"]}.compact.uniq.count > 1 &&
                   additional_ref.changes.try(:[],"data").try(:map){|l| l["actual_consignee_name"]}.compact.uniq.count < 2) ||
                  (additional_ref.changes.try(:[],"data").try(:first).present? && additional_ref.changes.try(:[],"data").try(:second).present? &&
                  !additional_ref.changes.try(:[],"data").try(:first)["actual_consignee_facility"].present? &&
                  !additional_ref.changes.try(:[],"data").try(:first)["actual_consignee_name"].present? &&
                   additional_ref.changes.try(:[],"data").try(:second)["actual_consignee_facility"].present? &&
                  !additional_ref.changes.try(:[],"data").try(:second)["actual_consignee_name"].present?)
    facility_code = additional_ref[:data]["actual_consignee_facility"]
    unless facility_code.present?
      update_data(additional_ref, nil)
      return
    end
    facility = Facility.where(code: facility_code).first
    unless facility.present?
      data = additional_ref.data
      data["actual_consignee_facility"] = additional_ref.changes.try(:[],"data").try(:first)["actual_consignee_facility"]
      additional_ref.save!
      return
    end
    update_data(additional_ref, facility)
  end

  def update_data(additional_ref, facility, current_user = nil)
    data = additional_ref.data
    additional_ref.data = get_data(data, facility)
    additional_ref.current_user_id = current_user.try(:id) if current_user.present?
    additional_ref.save!
  end

  def get_data(data, facility)
    data["actual_consignee_facility"] = facility.try(:code)
    data["actual_consignee_name"] = facility.try(:name)
    data["actual_consignee_address1"] = [facility.try(:address_line1), facility.try(:address_line2)].select(&:present?).join(", ")
    data["actual_consignee_city"] = facility.try(:city)
    data["actual_consignee_address2"] = [facility.try(:city), facility.try(:state), facility.try(:pin)].select(&:present?).join(", ")
    return data
  end

  def update_vehicle_details(event)
    manifest = event.try(:eventable)
    return unless manifest.present? && manifest.lrs.present?
    vn = manifest.try(:vehicle_number)
    tc = manifest.try(:truck_category_name)
    Rails.logger.info "vn_1 #{manifest}"
    return unless vn.present? || tc.present?
    manifest.lrs.each do |lr|
      Rails.logger.info "vn_lr #{lr}"
      additional_ref = lr.additional_ref
      additional_ref = lr.build_additional_ref_for_company unless additional_ref.present?
      update_adf_data(additional_ref, vn, tc) if additional_ref[:data].present?
    end
  end

  def update_adf_data(adf, vn, tc)
   adf[:data]["vehicle_number"] = vn
   adf[:data]["vehicle_category"] = tc
   adf.save!
  end
end

