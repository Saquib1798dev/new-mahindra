class AddMoreColumnsToUsers < ActiveRecord::Migration
  def self.up
    remove_column :users, :role
    add_column :users, :is_admin, :boolean
    add_column :users, :designation, :string, :limit => 10
    add_column :users, :pan, :string, :limit => 15
  end

  def self.down
    add_column :users, :role, :string
    remove_column :users, :is_admin
    remove_column :users, :designation
    remove_column :users, :pan
  end
end
