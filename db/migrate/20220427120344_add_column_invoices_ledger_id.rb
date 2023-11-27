class AddColumnInvoicesLedgerId < ActiveRecord::Migration
  def up
    add_column    :invoices, :credit_ledger_id, :integer unless column_exists?(:invoices, :credit_ledger_id)
  end

  def down
    remove_column :invoices, :credit_ledger_id if column_exists?(:invoices, :credit_ledger_id)
  end
end
