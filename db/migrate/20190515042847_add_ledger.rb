class AddLedger < ActiveRecord::Migration
  def up
    unless table_exists?(:ledgers)
      create_table :ledgers do |t|
        t.references  :ledgerable, polymorphic: true
        t.string      :ledger_type, limit: 20
        t.string      :ledger_name, limit: 50
        t.decimal     :min_balance, precision: 12, scale: 3
        t.decimal     :max_balance, precision: 12, scale: 3
        t.decimal     :current_balance, precision: 12, scale: 3
        t.boolean     :active
        t.userstamps
        t.timestamps
      end
      add_index :ledgers, [:ledgerable_type, :ledgerable_id]
    end
    unless table_exists?(:ledger_entries)
      create_table :ledger_entries do |t|
        t.references  :ledger
        t.references  :payment
        t.string      :entry_type, limit: 10
        t.string      :description , limit: 100
        t.decimal     :amount, precision: 12, scale: 3
        t.userstamps
        t.timestamps
      end
      add_index :ledger_entries, :ledger_id
      add_index :ledger_entries, [:payment_id, :entry_type]
    end
    CompanyPrivilege.create(name: "manage_ledgers", description: "Can Manage Ledgers", privilege_classification: "Settings")
  end

  def down
    drop_table :ledgers if table_exists?(:ledgers)
    drop_table :ledger_entries if table_exists?(:ledger_entries)
    CompanyPrivilege.where(name: "manage_ledgers", description: "Can Manage Ledgers", privilege_classification: "Settings").map(&:destroy)
  end
end
