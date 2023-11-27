class AddShipperIdtoCoordinatePairs < ActiveRecord::Migration
   def up
    add_column :coordinate_pairs, :shipper_id, :integer
  end

  def down
    remove_column :coordinate_pairs, :shipper_id
  end
end
