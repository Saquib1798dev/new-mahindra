class CreateConsignments < ActiveRecord::Migration
  def self.up
    create_table :consignments do |t|
      t.string :number
      t.string :status
      t.integer :lr_id
      t.integer :pickup_facility_id
      t.integer :drop_facility_id
      t.integer :pickup_user_id
      t.integer :drop_user_id
      t.string :order_number
      t.string :invoice_number
      t.text :notes

      t.timestamps
    end
  end

  def self.down
    drop_table :consignments
  end
end
