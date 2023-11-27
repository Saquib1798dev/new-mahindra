class AddDimensionalUomToConsignmentContents < ActiveRecord::Migration
  def self.up
    add_column :consignment_contents, :dimensional_uom, :string
  end

  def self.down
    remove_column :consignment_contents, :dimensional_uom
  end
end
