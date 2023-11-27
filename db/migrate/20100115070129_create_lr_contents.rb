class CreateLrContents < ActiveRecord::Migration
  def self.up
    create_table :lr_contents do |t|
      t.references :lr
      t.string     :product_name
      t.integer    :units
      t.string     :uom,    :limit => 20
      t.string     :length, :limit => 10
      t.string     :width,  :limit => 10
      t.string     :height, :limit => 10
      t.integer    :units_delivered
      t.integer    :units_damaged
      t.integer    :units_short
      t.integer    :creator_id
      t.integer    :updater_id
      t.timestamps
    end
  end

  def self.down
    drop_table :lr_contents
  end
end
