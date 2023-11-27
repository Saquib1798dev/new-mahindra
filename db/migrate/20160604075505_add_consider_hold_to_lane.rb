class AddConsiderHoldToLane < ActiveRecord::Migration
  def change
    add_column :coordinate_pairs, :consider_permit_hold, :string, limit: 1
  end
end
