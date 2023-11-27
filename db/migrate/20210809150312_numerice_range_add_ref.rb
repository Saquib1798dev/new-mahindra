class NumericeRangeAddRef < ActiveRecord::Migration
  def up
    add_column :numeric_ranges, :reference, :string unless column_exists?(:numeric_ranges, :reference) 
  end

  def down
    remove_column :numeric_ranges, :reference if column_exists?(:numeric_ranges, :reference) 
  end
end
