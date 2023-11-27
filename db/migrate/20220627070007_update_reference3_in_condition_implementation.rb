class UpdateReference3InConditionImplementation < ActiveRecord::Migration
  def up
    cct = CategoryCodeType.find_by_category("ConditionImplementation")
    cct.update_attributes!(reference_3_desc: "Attributes") if cct.present?

    conds = Condition.all.group_by(&:condition_implementation_id)
    impls = CategoryCode.where(id: conds.keys, category: 'ConditionImplementation').all
    impls.map { |impl| cond = conds[impl.id].first 
                next if cond.blank?
                attr_str = cond.condition_attrs.keys.join(",")
                impl.update_attributes(reference_3: attr_str)
    }

  end
  def down
    cct = CategoryCodeType.find_by_category("ConditionImplementation")
    cct.update_attributes!(reference_3_desc: nil) if cct.present?
  end
end
