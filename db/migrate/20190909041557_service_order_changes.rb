class ServiceOrderChanges < ActiveRecord::Migration
  def up
    add_column :supplementary_service_orders, :number, :string, limit: 20 unless column_exists?(:supplementary_service_orders, :number)
    CategoryCode.create(name: "Hours", category: "SupplementaryServiceUnitType") if CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").blank?
    # These are not required
    drop_table :supplementary_service_order_bills if table_exists?(:supplementary_service_order_bills)
    remove_column :service_items, :service_item_category_id if column_exists?(:service_items, :service_item_category_id)
    CategoryCodeType.find_by_category("ServiceItem").destroy if CategoryCodeType.find_by_category("ServiceItem").present?
    CategoryCode.where(name: ['Absolute', 'Bags', 'Cartons', 'Kgs', 'Ltrs', 'Pallets', 'Tonnes', 'Wooden Box'], category: "SupplementaryServiceUnitType").map(&:destroy)  
  end

  def down
    remove_column :supplementary_service_orders, :number if column_exists?(:supplementary_service_orders, :number)
    CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").map(&:destroy) unless CategoryCode.where(name: "Hours", category: "SupplementaryServiceUnitType").blank?
  end
end
