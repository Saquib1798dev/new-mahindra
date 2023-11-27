class AddRefererInSavedSearches < ActiveRecord::Migration
  def self.up
    remove_column :saved_searches, :display_query
    add_column    :saved_searches, :referer, :string, :limit => 80
  end

  def self.down
    remove_column :saved_searches, :referer
    add_column    :saved_searches, :display_query, :string, :limit => 50
  end
end
