class AddDoNumberToLrContents < ActiveRecord::Migration
  def self.up
    add_column :lr_contents, :delivery_order_number, :string
  end

  def self.down
    remove_column :lr_contents, :delivery_order_number
  end
end
