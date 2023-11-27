class RemovePanFromUsersTable < ActiveRecord::Migration
  def self.up
    remove_column :users, :pan
  end

  def self.down
    add_column :users, :pan, :string, :limit => 15
  end
end
