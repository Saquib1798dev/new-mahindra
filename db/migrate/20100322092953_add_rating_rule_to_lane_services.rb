class AddRatingRuleToLaneServices < ActiveRecord::Migration
  def self.up
    remove_column :lane_services, :from_date, :to_date,:min_charges,:fixed_charges_per_wt_unit,
      :forward_transportation_charges_per_wt_unit,:reverse_transportation_charges_per_wt_unit,
      :wt_unit, :rating_rule_logic
  end

  def self.down
    change_table :lane_services  do |t|
      t.date :from_date, :to_date
      t.float :min_charges
      t.float :fixed_charges_per_wt_unit
      t.float :forward_transportation_charges_per_wt_unit # Pro-ratable
      t.float :reverse_transportation_charges_per_wt_unit # Pro-ratable
      t.string :wt_unit
      t.text :rating_rule_logic #Currently defaulted and not changeable
    end

  end
end
