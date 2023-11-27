class AddMinimumUnitsToRatingRules < ActiveRecord::Migration
  def change
    add_column :rating_rules, :minimum_units, :decimal, :precision=>12, :scale=>3 unless column_exists?(:rating_rules, :miniumum_units)
  end
end
