class IncreaseQuerySizeInSavedSearches < ActiveRecord::Migration
  def self.up
    change_column :saved_searches, :query, :string, :limit => 150
    SavedSearch.transaction do
      SavedSearch.all.map do |saved_search|
        saved_search.update_attribute(:query, saved_search.display_query)
      end
    end
    remove_column :saved_searches, :display_query
  end

  def self.down
    add_column :saved_searches, :display_query, :string, :limit => 50
    SavedSearch.transaction do
      SavedSearch.all.map do |saved_search|
        saved_search.update_attribute(:display_query, saved_search.query)
      end
    end
    change_column :saved_searches, :query, :string, :limit => 50
  end
end
