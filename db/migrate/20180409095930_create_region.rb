class CreateRegion < ActiveRecord::Migration
  def self.up
    create_table :regions do |t|
      t.string :name
      t.references :company, index:true
      t.string :region_type
      t.string :state
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :regions
  end
end
