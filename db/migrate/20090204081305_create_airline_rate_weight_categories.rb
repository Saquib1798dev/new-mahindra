class CreateAirlineRateWeightCategories < ActiveRecord::Migration
  def self.up
    create_table :airline_rate_weight_categories do |t|
      t.integer :airline_rate_id
      t.float :weight
      t.float :rate

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :airline_rate_weight_categories
  end
end
