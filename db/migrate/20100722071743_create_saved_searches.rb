class CreateSavedSearches < ActiveRecord::Migration
  def self.up
    create_table :saved_searches do |t|
      t.string     :name,          :limit => 40
      t.string     :query,         :limit => 50
      t.string     :display_query, :limit => 50
      t.string     :model_name,    :limit => 25
      t.string     :engine_type,   :limit => 10
      t.integer    :creator_company_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :saved_searches
  end
end
