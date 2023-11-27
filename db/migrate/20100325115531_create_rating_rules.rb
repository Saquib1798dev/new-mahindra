class CreateRatingRules < ActiveRecord::Migration
  def self.up
    create_table :rating_rules do |t|
      t.integer :lane_service_id
      t.integer :period_id
      t.float :min_charges
      t.float :fixed_charges_per_wt_unit
      t.float :forward_transportation_charges_per_wt_unit # Pro-ratable
      t.float :reverse_transportation_charges_per_wt_unit # Pro-ratable
      t.string :wt_unit
      t.text :rating_rule_logic #Currently defaulted and not changeable
      t.timestamps
    end
  end

  def self.down
    drop_table :rating_rules
  end
end
