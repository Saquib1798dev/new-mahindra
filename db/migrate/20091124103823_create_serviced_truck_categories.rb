class CreateServicedTruckCategories < ActiveRecord::Migration
  def self.up
    create_table :serviced_truck_categories do |t|
      t.integer  :service_provider_id
      t.integer :truck_category_id
      t.timestamps
    end
  end

  def self.down
    drop_table :serviced_truck_categories
  end
end
