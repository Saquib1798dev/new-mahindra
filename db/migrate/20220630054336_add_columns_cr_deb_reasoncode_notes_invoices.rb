class AddColumnsCrDebReasoncodeNotesInvoices < ActiveRecord::Migration
  def up
    add_column :invoices, :credit_or_debit_reason_code, :integer unless column_exists?(:invoices, :credit_or_debit_reason_code)
  end

  def down
    remove_column :invoices, :credit_or_debit_reason_code if column_exists?(:invoices, :credit_or_debit_reason_code)
  end
end
