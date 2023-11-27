class InvoiceDetailChangesToTransportOrderExtensions < ActiveRecord::Migration
  def up
    add_column :transport_order_extensions, :invoice_eligible_date, :datetime unless column_exists?(:transport_order_extensions, :invoice_eligible_date)
    add_column :transport_order_extensions, :last_successful_reconciliation_date, :datetime unless column_exists?(:transport_order_extensions, :last_successful_reconciliation_date, :invoice_eligible_date)
    add_column :transport_order_extensions, :last_successful_reconciliation_state, :string, :limit => 30 unless column_exists?(:transport_order_extensions, :last_successful_reconciliation_state, :invoice_eligible_date)
  end

  def down
    remove_column :transport_order_extensions, :invoice_eligible_date if column_exists?(:transport_order_extensions, :invoice_eligible_date)
    remove_column :transport_order_extensions, :last_successful_reconciliation_state if column_exists?(:transport_order_extensions, :last_successful_reconciliation_state)
    remove_column :transport_order_extensions, :last_successful_reconciliation_date if column_exists?(:transport_order_extensions, :last_successful_reconciliation_date)
  end
end
