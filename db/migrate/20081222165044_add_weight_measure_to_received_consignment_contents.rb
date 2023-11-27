class AddWeightMeasureToReceivedConsignmentContents < ActiveRecord::Migration
  def self.up
    add_column :received_consignment_contents, :weight_measure, :string
  end

  def self.down
    remove_column :received_consignment_contents, :weight_measure
  end
end
