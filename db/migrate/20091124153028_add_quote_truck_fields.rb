class AddQuoteTruckFields < ActiveRecord::Migration
  def self.up
    add_column :quotes , :truck_type_id, :integer
    add_column :quotes , :truck_size_id, :integer
  end

  def self.down
    remove_column :quotes , :truck_type_id
    remove_column :quotes , :truck_size_id 
  end
end
