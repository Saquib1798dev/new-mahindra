class RedesignConsignmentContents < ActiveRecord::Migration
  def self.up
    add_column :consignment_contents, :quote_id, :integer
    add_column :consignment_contents, :weight_of_each_package, :float
    add_column :consignment_contents, :length, :string
    add_column :consignment_contents, :width, :string
    add_column :consignment_contents, :height, :string
  end

  def self.down
    remove_column :consignment_contents, :quote_id
    remove_column :consignment_contents, :weight_of_each_package
    remove_column :consignment_contents, :length
    remove_column :consignment_contents, :width
    remove_column :consignment_contents, :height
  end
end
