class AddOriginCoordinateIdAndDestinationCoordinateIdToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :origin_coordinate_id, :integer
    add_column :quotes, :destination_coordinate_id, :integer
  end

  def self.down
    remove_column :quotes, :origin_coordinate_id
    remove_column :quotes, :destination_coordinate_id
  end
end
