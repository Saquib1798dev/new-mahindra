class AddIsRatableUnitsExternal < ActiveRecord::Migration
  def up
    add_column :rating_rules, :is_rateable_units_external, :boolean unless column_exists?(:rating_rules, :is_rateable_units_external)
  end

  def down
    remove_column :rating_rules, :is_rateable_units_external if column_exists?(:rating_rules, :is_rateable_units_external)
  end
end
