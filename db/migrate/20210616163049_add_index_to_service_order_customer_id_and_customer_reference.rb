class AddIndexToServiceOrderCustomerIdAndCustomerReference < ActiveRecord::Migration
  def up
    add_index :supplementary_service_orders, [:customer_id, :customer_reference], name: 'index_on_customer_id_and_customer_reference'
  end

  def down
    remove_index :supplementary_service_orders, name: 'index_on_customer_id_and_customer_reference'
  end
end
