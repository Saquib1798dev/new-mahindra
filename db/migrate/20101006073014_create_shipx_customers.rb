class CreateShipxCustomers < ActiveRecord::Migration
  def self.up
    create_table   :shipx_customers do |t|
      t.integer    :company_id
	  t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :shipx_customers
  end
end
