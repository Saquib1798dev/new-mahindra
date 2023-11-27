class AddTransportOrderContractIdFieldToInvoice < ActiveRecord::Migration
  def up
    add_column    :invoices, :transport_order_contract_id, :integer unless column_exists?(:invoices, :transport_order_contract_id)
  end

  def down
    remove_column :invoices, :transport_order_contract_id if column_exists?(:invoices, :transport_order_contract_id)
  end
end
