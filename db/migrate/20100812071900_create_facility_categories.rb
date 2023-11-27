class CreateFacilityCategories < ActiveRecord::Migration
  def self.up
    create_table :facility_categories do |t|
      t.string :name, :limit => 50
      t.userstamps
    end
  end

  def self.down
    drop_table :facility_categories
  end
end
