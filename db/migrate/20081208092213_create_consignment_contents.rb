class CreateConsignmentContents < ActiveRecord::Migration
  def self.up
    create_table :consignment_contents do |t|
      t.string :description
      t.integer :units
      t.string :unit_type
      t.string :weight

      t.timestamps
    end
  end

  def self.down
    drop_table :consignment_contents
  end
end
