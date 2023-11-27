class FixTypoMinimumChargeInWeightcategories < ActiveRecord::Migration
  def self.up
    rename_column :service_provider_air_pickup_drop_charge_weight_categories, :mimimum_charge, :minimum_charge
  end

  def self.down
    rename_column :service_provider_air_pickup_drop_charge_weight_categories, :minimum_charge, :mimimum_charge
  end
end
