class ChangeLedgerEntriesDescriptionSize < ActiveRecord::Migration
  def up
    change_column :ledger_entries, :description, :string, :limit => 250
    add_column    :ledger_entries, :balance,     :decimal, :precision => 12, :scale => 3 unless column_exists?(:ledger_entries, :balance)
  end

  def down
    remove_column   :ledger_entries, :balance if column_exists?(:ledger_entries, :balance)
    change_column :ledger_entries, :description, :string, :limit => 249
  end
end
