class CreateBarcodedItems < ActiveRecord::Migration
  def self.up
    create_table :barcoded_items do |t|
      t.integer    :transport_order_id
      t.string     :barcode, :string, :limit => 50
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :barcoded_items
  end
end
