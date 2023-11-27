class AddIsCapitalColumnInCity < ActiveRecord::Migration
  def up
    add_column :cities, :is_capital, :boolean , :default => false unless column_exists?(:cities, :is_capital)
  end

  def down
    remove_column :cities, :is_capital if column_exists?(:cities, :is_capital)
  end
end
