class PutawayRules < ActiveRecord::Migration
  def up
    add_column :products, :storage_category_id, :integer
    add_column :products, :fifo_period, :string, limit: 64
    add_column :products, :master_pack_quantity, :integer
    add_column :locations, :zone, :string, limit: 64

    create_table :putaway_preferences do |t|
      t.integer     :facility_id
      t.integer     :storage_category_id
      t.integer     :priority
      t.string      :zone, limit: 64
      t.userstamps
      t.timestamps
    end

    create_table :zones do |t|
      t.integer     :facility_id
      t.string      :zone, limit:64
      t.userstamps
      t.timestamps
    end
  end

  def down
    remove_column :products, :storage_category_id
    remove_column :products, :fifo_period
    remove_column :products, :master_pack_quantity
    remove_column :locations, :zone

    drop_table :putaway_preferences
    drop_table :zones
  end
end
