class AddColumnFreeUnitsRatingRule < ActiveRecord::Migration
  def up
    add_column :rating_rules, :free_units, :decimal, :precision => 12, :scale => 3 unless column_exists?(:rating_rules, :free_units) 
  end

  def down
    remove_column :rating_rules, :free_units if column_exists?(:rating_rules, :free_units) 
  end

end
