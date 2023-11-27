class AddShipperIdToLrs < ActiveRecord::Migration
  def self.up
    add_column :lrs, :shipper_id, :integer
  end

  def self.down
    remove_column :lrs, :shipper_id
  end
end
