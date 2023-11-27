class AddWeightMeasureToConsignmentContentsTable < ActiveRecord::Migration
  def self.up
    add_column :consignment_contents, :weight_measure, :string, :limit => "10"
  end

  def self.down
    remove_column :consignment_contents, :weight_measure
  end
end
