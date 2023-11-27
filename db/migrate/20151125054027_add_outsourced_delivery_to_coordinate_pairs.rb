class AddOutsourcedDeliveryToCoordinatePairs < ActiveRecord::Migration
  def change
    add_column  :coordinate_pairs, :is_outsourced_delivery_lane, :boolean, default: false
  end
end
