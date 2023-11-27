class RenameLedgerEntryPaymentAsEntity < ActiveRecord::Migration
  def up
    rename_column :ledger_entries, :payment_id, :ledger_entry_entity_id if column_exists?(:ledger_entries, :payment_id)
    add_column    :ledger_entries, :ledger_entry_entity_type, :string unless column_exists?(:ledger_entries, :ledger_entry_entity_type)

    LedgerEntry.update_all(ledger_entry_entity_type: LedgerEntry::ENTITY_TYPE_PAYMENT)
  end

  def down
    remove_column :ledger_entries, :ledger_entry_entity_type if column_exists?(:ledger_entries, :ledger_entry_entity_type)
  end
end
