class MllHold
  def add_hold_types_to_company_or_facility(current_user, object, creator, holds, _create = true)
    if object.is_a?(Company)
      entity_type = creator.vendors.include?(object) ? VENDOR : CUSTOMER
    else
      entity_type = HoldType::ENTITY_TYPE['Branch/Facilities']
    end
    hold_types = HoldType.fetch_entity(entity_type)

    holds[:hold] = [holds[:hold]]
    holds[:hold] = holds[:hold].flatten.select {|h| h[:hold_state] } if _create
    hold_type_passed = holds[:hold].flatten.map {|v| v[:hold_type]}
    params = adding_params(hold_type_passed,entity_type,hold_types, current_user)
    if _create
      Hold.create_hold_details(object,params,false)
    else
      params_for_create = {}
      params_for_remove = {}

      holds[:hold].flatten.each do |h|
        if h[:hold_state]
          hold_type_passed = holds[:hold].flatten.select {|h| h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_create = adding_params(hold_type_passed,entity_type,hold_types, current_user)
          params_for_create[:hold_type][:ids] = params_for_create[:hold_type][:ids] - object.holds.map(&:hold_type_id).map(&:to_s)
        else
          hold_type_passed = holds[:hold].flatten.select {|h| !h[:hold_state] }.map {|v| v[:hold_type]}
          params_for_remove = adding_params(hold_type_passed,entity_type,hold_types, current_user)
          #params_for_remove[:hold_type][:ids] = object.holds.map(&:hold_type_id).map(&:to_s) - params_for_remove[:hold_type][:ids]
          params_for_remove[:hold] = {}
          object.holds.each do |f|
            params_for_remove[:hold]["#{f.hold_type_id}"] = f.id
          end
        end
      end
      Hold.create_hold_details(object,params_for_create,false) if params_for_create.present?
      Hold.remove_hold_details(object,params_for_remove,false) if params_for_remove[:hold].present?
    end
  end

  def adding_params(hold_type_passed,entity_type,hold_types, current_user)
    hold_type_ids = hold_types.where(hold_type: hold_type_passed).pluck('id')
    raise APIError.new(message: "Invalid Hold Type", status: APIError::RecordInvalid, code: "API00042") if hold_type_passed.size != hold_type_ids.size
    params = {type: entity_type, current_user_id: current_user.id, hold_type: {ids:  hold_type_ids.map(&:to_s) }}
    hold_types.each do |ht|
      params[:hold_type][ht.id.to_s] = {remarks: "Through AutoHold", date_and_time: Time.now.to_s}
    end
    params
  end

  def add_primary_customer_to_hold(event)
    company = event.eventable
    creator_company = event.try(:creator).try(:employed_by)
    is_p = creator_company.primary_customer?(company)
    Rails.logger.info("Company Created EVnt: is_p: #{is_p} & company: #{company.name}")
    return unless is_p
    add_hold_types_to_company_or_facility(event.try(:creator), company, creator_company, {hold: {hold_type: "Customer Master not yet received", hold_state: true}}, false)
  end

end
