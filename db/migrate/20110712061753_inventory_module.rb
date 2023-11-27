class InventoryModule < ActiveRecord::Migration
  def self.up
    create_table  :inventories do |t|
      t.integer   :manufacturer_id
      t.string    :product_id
      t.integer   :owner_id
      t.integer   :facility_id
      t.integer   :quantity
      t.userstamps
      t.timestamps
    end

    create_table  :inventory_audits do |t|
      t.integer   :manufacturer_id
      t.string    :product_id
      t.integer   :owner_id
      t.integer   :facility_id
      t.string    :operation, :limit=>15
      t.string    :reason_code, :limit=>15
      t.integer   :manifest_id
      t.integer   :consignment_id
      t.string    :additional_reference, :limit => 50
      t.string    :adjustment_notes, :limit=>255
      t.datetime  :operation_date
      t.integer   :quantity_before
      t.integer   :quantity_after
      t.integer   :tran_quantity
      t.userstamps
      t.timestamps
    end

    add_column :facilities, :track_inventory, :boolean
    add_column :company_relationships, :track_inventory, :boolean

  end

  def self.down
    remove_column :facilities, :track_inventory
    remove_column :company_relationships, :track_inventory
    drop_table :inventory_audits
    drop_table :inventories
  end
end
