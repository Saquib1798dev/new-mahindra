class CreateConsignmentItems < ActiveRecord::Migration
  def self.up
    create_table :consignment_items do |t|
      t.string :item_number
      t.string :order_number
      t.string :description
      t.integer :units

      t.timestamps
    end
  end

  def self.down
    drop_table :consignment_items
  end
end
