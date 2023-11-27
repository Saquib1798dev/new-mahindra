class AddPayorAndPayeeToPayments < ActiveRecord::Migration
  def self.up
    add_column :payments, :payor_id, :integer
    add_column :payments, :payee_id, :integer
  end

  def self.down
    remove_column :payments, :payor_id
    remove_column :payments, :payee_id
  end
end
