class AddMinChargeToShipperCommission < ActiveRecord::Migration
  def self.up
    add_column :shipper_charge_categories, :min_charge, :float
    rename_column :shipper_charge_categories, :commission, :percentage_commission
  end

  def self.down
    remove_column :shipper_charge_categories, :min_charge
    rename_column :shipper_charge_categories, :percentage_commission, :commission
  end
end
