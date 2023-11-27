class AddNewColumnToProduct < ActiveRecord::Migration
  def self.up
    add_column :products, :is_default, :boolean unless column_exists?(:products, :is_default)
  end

  def self.down
    remove_column :products, :is_default if column_exists?(:products, :is_default)
  end
end
