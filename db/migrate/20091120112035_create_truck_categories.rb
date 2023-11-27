class CreateTruckCategories < ActiveRecord::Migration
  def self.up
    create_table :truck_categories do |t|
      t.string  :name
      t.integer :truck_size_id
      t.integer :truck_type_id
      t.float :max_weight
      t.float :pct_weight_tolerance 
      t.float :max_volume
      t.float :pct_volume_tolerance 
      t.float :max_length
      t.float :max_width
      t.float :max_height
      t.timestamps
    end
  end

  def self.down
    drop_table :truck_categories
  end
end
