class AddDisplayQueryInSavedSearches < ActiveRecord::Migration
  def self.up
    add_column :saved_searches, :display_query, :string, :limit => 50
  end

  def self.down
    remove_column :saved_searches, :display_query
  end
end
