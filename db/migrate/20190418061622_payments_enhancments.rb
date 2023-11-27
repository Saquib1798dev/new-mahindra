class PaymentsEnhancments < ActiveRecord::Migration
  def up
    add_column :payments, :payee_payment_account_id, :integer       unless column_exists?(:payments, :payee_payment_account_id)
    add_column :payments, :tds_percentage, :decimal, :precision => 12, :scale => 3 unless column_exists?(:payments, :tds_percentage)
    add_column :payments, :tds_amount, :decimal, :precision => 12, :scale => 3 unless column_exists?(:payments, :tds_amount)
    add_column :payments, :status, :string, :limit => 20            unless column_exists?(:payments, :status)
    add_column :payments, :published, :boolean, :default => false   unless column_exists?(:payments, :published)
    add_column :payments, :active, :boolean, :default => true       unless column_exists?(:payments, :active)
    add_column :payments, :shipx_payment_reference, :string, :limit => 30 unless column_exists?(:payments, :shipx_payment_reference)
    add_index  :payments, :shipx_payment_reference, unique: true   unless index_exists?(:payments, :shipx_payment_reference)
    CategoryCodeType.create(category: 'PaymentType', managed_by_shipx_customer: false)
    CategoryCode.create(name: 'Cash', category: 'PaymentType', description: 'Cash')
    CategoryCode.create(name: 'Card', category: 'PaymentType', description: 'Card')
    CategoryCode.create(name: 'Cheque', category: 'PaymentType', description: 'Cheque')
    CategoryCode.create(name: 'DD', category: 'PaymentType', description: 'DD')
    CategoryCode.create(name: 'Fuel Card', category: 'PaymentType', description: 'Fuel Card')
    CategoryCode.create(name: 'NEFT', category: 'PaymentType', description: 'NEFT- Bank Transfer')
    CategoryCodeType.create(category: 'TDSPercentage', managed_by_shipx_customer: true)
    CategoryCode.create(name: '0', category: 'TDSPercentage', description: '0%')
    CategoryCode.create(name: '2', category: 'TDSPercentage', description: '2%')
    CategoryCode.create(name: '5', category: 'TDSPercentage', description: '5%')
    CategoryCode.create(name: '10', category: 'TDSPercentage', description: '10%')
    CategoryCode.create(name: '20', category: 'TDSPercentage', description: '20%')
  end

  def down
    remove_index  :payments, :shipx_customer_reference              if index_exists?(:payments, :shipx_customer_reference)
    remove_column :payments, :payee_payment_account_id              if column_exists?(:payments, :payee_payment_account_id)
    remove_column :payments, :tds_percentage                        if column_exists?(:payments, :tds_percentage)
    remove_column :payments, :tds_amount                            if column_exists?(:payments, :tds_amount)
    remove_column :payments, :status                                if column_exists?(:payments, :status)
    remove_column :payments, :published                             if column_exists?(:payments, :published)
    remove_column :payments, :active                                if column_exists?(:payments, :active)
    remove_column :payments, :shipx_payment_reference               if column_exists?(:payments, :shipx_payment_reference)
    CategoryCodeType.where(category: 'PaymentType', managed_by_shipx_customer: false).delete_all
    CategoryCode.where(name: 'Cash', category: 'PaymentType', description: 'Cash').delete_all
    CategoryCode.where(name: 'Card', category: 'PaymentType', description: 'Card').delete_all
    CategoryCode.where(name: 'Cheque', category: 'PaymentType', description: 'Cheque').delete_all
    CategoryCode.where(name: 'DD', category: 'PaymentType', description: 'DD').delete_all
    CategoryCode.where(name: 'Fuel Card', category: 'PaymentType', description: 'Fuel Card').delete_all
    CategoryCode.where(name: 'NEFT', category: 'PaymentType', description: 'NEFT- Bank Transfer').delete_all
    CategoryCodeType.where(category: 'TDSPercentage', managed_by_shipx_customer: true).delete_all
    CategoryCode.where(name: '0', category: 'TDSPercentage', description: '0%').delete_all
    CategoryCode.where(name: '2', category: 'TDSPercentage', description: '2%').delete_all
    CategoryCode.where(name: '5', category: 'TDSPercentage', description: '5%').delete_all
    CategoryCode.where(name: '10', category: 'TDSPercentage', description: '10%').delete_all
    CategoryCode.where(name: '20', category: 'TDSPercentage', description: '20%').delete_all
  end
end
