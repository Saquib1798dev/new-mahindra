class FixUnitsReceivedTypoInReceivedConsignmentContents < ActiveRecord::Migration
  def self.up
    rename_column :received_consignment_contents, :units_recieved, :units_received
  end

  def self.down
    rename_column :received_consignment_contents, :units_received, :units_recieved
  end
end
