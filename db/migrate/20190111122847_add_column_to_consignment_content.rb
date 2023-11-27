class AddColumnToConsignmentContent < ActiveRecord::Migration
  def self.up
		add_column :consignment_contents, :inventory_reference, :string
		add_column :consignment_contents, :delivery_order_number, :string
		add_column :consignment_contents, :weight, :decimal, :precision => 12, :scale => 3
		add_column :consignment_contents, :weight_measure, :string, :limit => 10
  end

  def self.down
  	remove_column :consignment_contents, :inventory_reference
  	remove_column :consignment_contents, :delivery_order_number
  	remove_column :consignment_contents, :weight
  	remove_column :consignment_contents, :weight_measure
  end
end
