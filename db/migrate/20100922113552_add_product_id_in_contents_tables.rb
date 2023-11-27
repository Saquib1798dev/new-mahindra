class AddProductIdInContentsTables < ActiveRecord::Migration
  def self.up
    add_column :consignment_contents, :product_id, :integer
    add_column :lr_contents, :product_id, :integer
    add_column :requests, :instructions, :text
    add_column :products, :notes, :text
  end

  def self.down
    remove_column :consignment_contents, :product_id
    remove_column :lr_contents, :product_id
    remove_column :requests, :instructions
    remove_column :products, :notes
  end
end
