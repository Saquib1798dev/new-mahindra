class CreateServices < ActiveRecord::Migration
  def self.up
    create_table :services do |t|
      t.string  :name
      t.boolean :is_partial_load
      t.float   :min_weight   # Default weight ranges 
      t.float   :max_weight   # Default weight ranges 
      t.boolean :is_hub_and_spoke  #Following attributes are useful only if is_partial_load is true
      t.timestamps
    end
  end

  def self.down
    drop_table :services
  end
end
