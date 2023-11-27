class AddUnitRangeToRatingRules < ActiveRecord::Migration
  def self.up
    add_column :rating_rules, :lower_unit_limit, :float
    add_column :rating_rules, :higher_unit_limit, :float
  end

  def self.down
    remove_column :rating_rules, :lower_unit_limit
    remove_column :rating_rules, :higher_unit_limit
  end
end
