class AddDimensionalWtToConsignmentContents < ActiveRecord::Migration
  def self.up
    add_column :consignment_contents, :dimensional_weight, :float
  end

  def self.down
    remove_column :consignment_contents, :dimensional_weight
  end
end
