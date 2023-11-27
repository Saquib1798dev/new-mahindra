class CreateShipperChargeCategories < ActiveRecord::Migration
  def self.up
    create_table :shipper_charge_categories do |t|
      t.string :category_description
      t.float :commission
      t.integer :credit_days

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :shipper_charge_categories
  end
end
