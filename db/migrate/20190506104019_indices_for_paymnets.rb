class IndicesForPaymnets < ActiveRecord::Migration
  def up
    add_index :payments, [:payor_id, :payment_date, :status] unless index_exists? :payments, [:payor_id, :payment_date, :status]
    add_index :payments, [:payee_id, :payment_date, :status] unless index_exists? :payments, [:payee_id, :payment_date, :status]
  end

  def down
    remove_index :payments, [:payor_id, :payment_date, :status] if index_exists? :payments, [:payor_id, :payment_date, :status]
    remove_index :payments, [:payee_id, :payment_date, :status] if index_exists? :payments, [:payee_id, :payment_date, :status]
  end
end
