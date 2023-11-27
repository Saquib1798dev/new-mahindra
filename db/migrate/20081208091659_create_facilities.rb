class CreateFacilities < ActiveRecord::Migration
  def self.up
    create_table :facilities do |t|
      t.string :name
      t.string :address
      t.string :phone_number
      t.integer :company_id

      t.timestamps
    end
  end

  def self.down
    drop_table :facilities
  end
end
