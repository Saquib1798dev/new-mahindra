class SupplementaryServiceOrderChanges < ActiveRecord::Migration
  def up
    rename_column :supplementary_service_orders, :service_id, :provided_service_option_id                 if column_exists?(:supplementary_service_orders, :service_id)
    add_column :supplementary_service_orders, :vendor_supplementary_service_order_bill_id, :integer unless column_exists?(:supplementary_service_orders, :vendor_supplementary_service_order_bill_id)
    add_column :supplementary_service_orders, :customer_supplementary_service_order_bill_id, :integer unless column_exists?(:supplementary_service_orders, :customer_supplementary_service_order_bill_id)
  end

  def down
    rename_column :supplementary_service_orders, :provided_service_option_id,  :service_id                if column_exists?(:supplementary_service_orders, :provided_service_option_id)
    remove_column :supplementary_service_orders, :vendor_supplementary_service_order_bill_id if column_exists?(:supplementary_service_orders, :vendor_supplementary_service_order_bill_id)
    remove_column :supplementary_service_orders, :customer_supplementary_service_order_bill_id if column_exists?(:supplementary_service_orders, :customer_supplementary_service_order_bill_id)
  end
end
