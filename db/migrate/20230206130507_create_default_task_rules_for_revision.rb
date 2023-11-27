class CreateDefaultTaskRulesForRevision < ActiveRecord::Migration
  def up
    ShipxCustomer.select(:company_id).map(&:company_id).each do |company_id|
      next if company_id.blank?

      existing_rule_for_weight_revision_task = RevisionTaskType.fetch_revision_task_types(company_id).where(revision_type_id: 1).first
      if existing_rule_for_weight_revision_task.present?
        cond_impl = CategoryCode.where(name: "Always",category: "ConditionImplementation",company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation").last
        cond_impl = CategoryCode.create(name: "Always",category: "ConditionImplementation", company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation") unless cond_impl.present?
        cond = Condition.where(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
        cond = Condition.create!(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {""=>""}) unless cond.present?
        task_activity = CategoryCode.where(name: "Weight Revision", category: "TaskActivities" ,company_id: company_id).last
        task_activity = CategoryCode.create!(name: "Weight Revision", category: "TaskActivities", company_id: company_id) if task_activity.blank?
        TaskRule.create!(event_type: Event::WEIGHT_REVISION, entity_type: "RevisionRequestHeader", sequence: 1, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_rule_for_weight_revision_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
      end

      existing_rule_for_charge_revision_task = RevisionTaskType.fetch_revision_task_types(company_id).where(revision_type_id: 2).first
      if existing_rule_for_charge_revision_task.present?
        cond_impl = CategoryCode.where(name: "Always",category: "ConditionImplementation",company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation").last
        cond_impl = CategoryCode.create(name: "Always",category: "ConditionImplementation", company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation") unless cond_impl.present?
        cond = Condition.where(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
        cond = Condition.create!(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {""=>""}) unless cond.present?
        task_activity = CategoryCode.where(name: "Charge Revision", category: "TaskActivities" ,company_id: company_id).last
        task_activity = CategoryCode.create!(name: "Charge Revision", category: "TaskActivities", company_id: company_id) if task_activity.blank?
        TaskRule.create!(event_type: Event::CHARGE_REVISION, entity_type: "RevisionRequestHeader", sequence: 1, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_rule_for_charge_revision_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
      end

      existing_rule_for_contract_charge_revision_task = RevisionTaskType.fetch_revision_task_types(company_id).where(revision_type_id: 4).first
      if existing_rule_for_contract_charge_revision_task.present?
        cond_impl = CategoryCode.where(name: "Always",category: "ConditionImplementation",company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation").last
        cond_impl = CategoryCode.create(name: "Always",category: "ConditionImplementation", company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation") unless cond_impl.present?
        cond = Condition.where(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
        cond = Condition.create!(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {""=>""}) unless cond.present?
        task_activity = CategoryCode.where(name: "Contract Charge Revision", category: "TaskActivities" ,company_id: company_id).last
        task_activity = CategoryCode.create!(name: "Contract Charge Revision", category: "TaskActivities", company_id: company_id) if task_activity.blank?
        TaskRule.create!(event_type: Event::CONTRACT_CHARGE_REVISION, entity_type: "RevisionRequestHeader", sequence: 1, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_rule_for_contract_charge_revision_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
      end

      existing_rule_for_service_provider_revision_task = RevisionTaskType.fetch_revision_task_types(company_id).where(revision_type_id: 3).first
      if existing_rule_for_service_provider_revision_task.present?
        cond_impl = CategoryCode.where(name: "Always",category: "ConditionImplementation",company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation").last
        cond_impl = CategoryCode.create(name: "Always",category: "ConditionImplementation", company_id: company_id, reference_1: "CanCreateRevisionTask", reference_2: "can_allow_first_task_creation") unless cond_impl.present?
        cond = Condition.where(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id).last
        cond = Condition.create!(condition_name: "Unconditional Revision", shipx_customer_id: company_id, condition_implementation_id: cond_impl&.id, condition_attrs: {""=>""}) unless cond.present?
        task_activity = CategoryCode.where(name: "Service Provider Revision", category: "TaskActivities" ,company_id: company_id).last
        task_activity = CategoryCode.create!(name: "Service Provider Revision", category: "TaskActivities", company_id: company_id) if task_activity.blank?
        TaskRule.create!(event_type: Event::CONSIGNMENT_SERVICE_PROVIDER_REVISION, entity_type: "RevisionRequestHeader", sequence: 1, condition_id: cond.id, shipx_customer_id: company_id, task_type_id: existing_rule_for_service_provider_revision_task.task_type_id, activity: task_activity&.name, assigned_to_facility_type: "Event Facility") if cond.present?
      end
    end
  end

  def down
  end
end
