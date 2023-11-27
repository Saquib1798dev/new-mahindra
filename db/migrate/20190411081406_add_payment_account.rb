class AddPaymentAccount < ActiveRecord::Migration
  def up
    unless table_exists?(:payment_accounts)
      create_table :payment_accounts do |t|
        t.string      :account_name, limit: 50
        t.string      :account_number, limit: 50
        t.string      :account_provider_name, limit: 50
        t.string      :account_provider_identifier, limit: 50
        t.string      :account_provider_description, limit: 100
        t.string      :type, limit: 20
        t.string      :phone_no, limit:20 
        t.references  :payment_account_entity, polymorphic: true, null: false
        t.boolean     :active
        t.userstamps
        t.timestamps
      end
      add_index :payment_accounts, [:payment_account_entity_type, :payment_account_entity_id], :name => 'idx_payment_accounts_on_entity'
    end
    CategoryCodeType.create(category: 'PaymentAccountType', managed_by_shipx_customer: false)
    CategoryCode.create(name: 'NEFT', category: 'PaymentAccountType', description: 'NEFT- Bank Transfer')
  end

  def down
    CategoryCode.where(name: 'NEFT', category: 'PaymentAccountType').first.destroy
    CategoryCodeType.where(category: 'PaymentAccountType').first.destroy
    if table_exists?(:payment_accounts)
      drop_table :payment_accounts
    end
  end
end
