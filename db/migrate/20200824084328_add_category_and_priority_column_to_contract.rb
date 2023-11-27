class AddCategoryAndPriorityColumnToContract < ActiveRecord::Migration
  def up 
    add_column :contracts, :category, :string unless column_exists?(:contracts, :category)
    add_column :contracts, :priority, :integer unless column_exists?(:contracts, :priority)
  end

  def down
    remove_column :contracts, :category if column_exists?(:contracts, :category)
    remove_column :contracts, :priority if column_exists?(:contracts, :priority)
  end
end
