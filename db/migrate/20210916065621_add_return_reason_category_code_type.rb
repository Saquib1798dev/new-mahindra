class AddReturnReasonCategoryCodeType < ActiveRecord::Migration
  def up
    add_column :transport_orders, :return_reason_code_id, :integer unless column_exists?(:transport_orders, :return_reason_code_id)
    CategoryCodeType.create(category: "ReturnReason", managed_by_shipx_customer: true, managed_by_shipx_customer: true, reference_1_desc: "FOC",reference_1_type: CategoryCode::BOOLEAN_VALUES, reference_2_desc: "Create Return Lr", reference_2_type: CategoryCode::BOOLEAN_VALUES) if CategoryCodeType.find_by_category("ReturnReason").blank?
  end

  def down
    remove_column :transport_orders, :return_reason_code_id if column_exists?(:transport_orders, :return_reason_code_id)
    CategoryCodeType.find_by_category("ReturnReason").destroy if CategoryCodeType.find_by_category("ReturnReason").present?
  end
end
