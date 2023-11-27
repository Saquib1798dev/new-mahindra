class RenameWeightToAboveWeightInAirlineRateWeightCategories < ActiveRecord::Migration
  def self.up
    rename_column :airline_rate_weight_categories, :weight, :weight_lower_limit
  end

  def self.down
    rename_column :airline_rate_weight_categories,  :weight_lower_limit, :weight
  end
end
