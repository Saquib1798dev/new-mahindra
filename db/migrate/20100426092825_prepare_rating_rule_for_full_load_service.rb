class PrepareRatingRuleForFullLoadService < ActiveRecord::Migration
  def self.up
    rename_column :rating_rules, :fixed_charges_per_wt_unit, :fixed_charges_per_unit
    rename_column :rating_rules, :forward_transportation_charges_per_wt_unit, :forward_transportation_charges_per_unit
    rename_column :rating_rules, :wt_unit, :unit
    add_column    :rating_rules, :is_for_full_load, :boolean, :default => false
    add_column    :rating_rules, :serviced_truck_category_id, :integer
    RatingRule.all.each { |r| r.rating_rule_logic = nil; r.save }
  end

  def self.down
    rename_column :rating_rules, :fixed_charges_per_unit, :fixed_charges_per_wt_unit
    rename_column :rating_rules, :forward_transportation_charges_per_unit, :forward_transportation_charges_per_wt_unit
    rename_column :rating_rules, :unit, :wt_unit
    remove_column :rating_rules, :is_for_full_load
    remove_column :rating_rules, :serviced_truck_category_id
    RatingRule.all.each { |r| r.rating_rule_logic = nil; r.save }
  end
end
