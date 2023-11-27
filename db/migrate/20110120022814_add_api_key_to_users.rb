class AddApiKeyToUsers < ActiveRecord::Migration
  def self.up
    add_column :users, :api_key, :string, :limit => 60
    add_index :users, :api_key
  end

  def self.down
    remove_index :users, :api_key
    remove_column :users, :api_key
  end
end
