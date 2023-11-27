class CreateDefaultTaskRulesForMva < ActiveRecord::Migration
  def up
    ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?

      existing_mva_rule_for_first_level_task = VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(company_id).where(vehicle_check_type_id: MarketVehicleAuth::ACTIVITYTYPE_FIRST_LEVEL).last
      if existing_mva_rule_for_first_level_task.present?
        cond_impl = CategoryCode.where(name: "Always",category: "ConditionImplementation",company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "can_allow_first_task_creation").last
        cond_impl = CategoryCode.create(name: "Always",category: "ConditionImplementation", company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "can_allow_first_task_creation") unless cond_impl.present?
        cond = Condition.where(condition_name: "No condition", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
        cond = Condition.create!(condition_name: "No condition", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {""=>""}) unless cond.present?
        task_activity = CategoryCode.where(name: "Request For Market Vehicle Auth", category: "TaskActivities" ,company_id: company_id).last
        task_activity = CategoryCode.create!(name: "Request For Market Vehicle Auth", category: "TaskActivities", company_id: company_id) if task_activity.blank?
        TaskRule.create!(event_type: Event::MARKET_VEHICLE_REQUEST_CREATED, entity_type: "Quote", sequence: 1, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_mva_rule_for_first_level_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
      end

      existing_mva_rule_for_sec_level_task = VehicleCheckInApprovalTaskType.fetch_vehicle_check_in_approval_task_types(company_id).where(vehicle_check_type_id: MarketVehicleAuth::ACTIVITYTYPE_SECOND_LEVEL).last
      if existing_mva_rule_for_sec_level_task.present?

       delex_extension = Extension.where(extension_point: "market_vehicle_extended_properties", company_id: company_id, class_name: "DelexExtendedProperty", method_name: "custom_market_vehicle_extended_properties").last
        if delex_extension.present?
          cond_impl = CategoryCode.where(name: "MVA freight greater than hire amount",category: "ConditionImplementation",company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value").last
          cond_impl = CategoryCode.create(name: "MVA freight greater than hire amount",category: "ConditionImplementation", company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value") unless cond_impl.present?
          cond = Condition.where(condition_name: "MVA freight greater than 5000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
          cond = Condition.create!(condition_name: "MVA freight greater than 5000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {"hire_amount"=>"5000"}) unless cond.present?
          task_activity = CategoryCode.where(name: "Request For Market Vehicle Auth", category: "TaskActivities" ,company_id: company_id).last
          task_activity = CategoryCode.create!(name: "Request For Market Vehicle Auth", category: "TaskActivities", company_id: company_id) if task_activity.blank?
          TaskRule.create!(event_type: Event::MARKET_VEHICLE_REQUEST_CREATED, entity_type: "Quote", sequence: 2, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_mva_rule_for_sec_level_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
        end

       vt_extension = Extension.where(extension_point: "market_vehicle_extended_properties", company_id: company_id, class_name: "VtExtendedProperty", method_name: "custom_market_vehicle_extended_properties").last
        if vt_extension.present?
          cond_impl = CategoryCode.where(name: "MVA freight greater than hire amount",category: "ConditionImplementation",company_id: [company_id, nil], reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value").last
          cond_impl = CategoryCode.create(name: "MVA freight greater than hire amount",category: "ConditionImplementation", company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value") unless cond_impl.present?
          cond = Condition.where(condition_name: "MVA freight greater than 100000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
          cond = Condition.create!(condition_name: "MVA freight greater than 100000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {"hire_amount"=>"100000"}) unless cond.present?
          task_activity = CategoryCode.where(name: "Request For Market Vehicle Auth", category: "TaskActivities" ,company_id: company_id).last
          task_activity = CategoryCode.create!(name: "Request For Market Vehicle Auth", category: "TaskActivities", company_id: company_id) if task_activity.blank?
          TaskRule.create!(event_type: Event::MARKET_VEHICLE_REQUEST_CREATED, entity_type: "Quote", sequence: 2, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_mva_rule_for_sec_level_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
        end

       vx_extension = Extension.where(extension_point: "market_vehicle_extended_properties", company_id: company_id, class_name: "VxExtendedProperty", method_name: "custom_market_vehicle_extended_properties").last
        if vx_extension.present?
          cond_impl = CategoryCode.where(name: "MVA freight greater than hire amount",category: "ConditionImplementation",company_id: [company_id, nil], reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value").last
          cond_impl = CategoryCode.create(name: "MVA freight greater than hire amount",category: "ConditionImplementation", company_id: company_id, reference_1: "CanAllowTaskCreationForMva", reference_2: "validate_freight_charge_value") unless cond_impl.present?
          cond = Condition.where(condition_name: "MVA freight greater than 5000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
          cond = Condition.create!(condition_name: "MMVA freight greater than 5000", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {"hire_amount"=>"5000"}) unless cond.present?
          task_activity = CategoryCode.where(name: "Request For Market Vehicle Auth", category: "TaskActivities" ,company_id: company_id).last
          task_activity = CategoryCode.create!(name: "Request For Market Vehicle Auth", category: "TaskActivities", company_id: company_id) if task_activity.blank?
          TaskRule.create!(event_type: Event::MARKET_VEHICLE_REQUEST_CREATED, entity_type: "Quote", sequence: 2, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_mva_rule_for_sec_level_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
        end

      end
    end
  end

  def down
  end
end
