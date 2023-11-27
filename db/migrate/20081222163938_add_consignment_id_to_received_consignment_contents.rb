class AddConsignmentIdToReceivedConsignmentContents < ActiveRecord::Migration
  def self.up
    add_column :received_consignment_contents, :consignment_id, :integer
  end

  def self.down
    remove_column :received_consignment_contents, :consignment_id
  end
end
