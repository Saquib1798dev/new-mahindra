class ConsignmentIdShouldBeInteger < ActiveRecord::Migration
  def self.up
    change_column :consignment_items, :consignment_id, :integer
  end

  def self.down
    change_column :consignment_items, :consignment_id, :datetime
  end
end
