class AdditionalRefUiGroup < ActiveRecord::Migration
  def up
    add_column :additional_ref_configs, :ui_group_category_code_id, :integer unless column_exists?(:additional_ref_configs, :ui_group_category_code_id)
    cct = CategoryCodeType.where(category: "AdditionalRefGroup", managed_by_shipx_customer: true)
    cct = CategoryCodeType.create(category: "AdditionalRefGroup", managed_by_shipx_customer: true) unless cct.present?
  end

  def down
    remove_column :additional_ref_configs, :ui_group_category_code_id if column_exists?(:additional_ref_configs, :ui_group_category_code_id)
    CategoryCode.where(category: "AdditionalRefGroup").map(&:destroy)
  end
end
