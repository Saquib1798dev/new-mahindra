class AddCreatedAtUpdatedAtInCities < ActiveRecord::Migration
  def self.up
    add_column :cities, :created_at, :datetime
    add_column :cities, :updated_at, :datetime
    City.update_all({:created_at => Time.now, :updated_at => Time.now}, {})
  end

  def self.down
    remove_column :cities, :created_at
    remove_column :cities, :updated_at
  end
end
