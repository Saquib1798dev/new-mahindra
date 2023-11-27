class AddColumnToRatingRule < ActiveRecord::Migration
  def up
    add_column :rating_rules, :range_uom, :string unless column_exists?(:rating_rules, :range_uom)
  end

  def down
    remove_column :rating_rules, :range_uom if column_exists?(:rating_rules, :range_uom)
  end
end
