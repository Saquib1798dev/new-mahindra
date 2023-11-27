class OldCreateVehicles < ActiveRecord::Migration
  def self.up
    create_table :vehicles do |t|
      t.string :registration_number, :limit => 20
      t.string :permit_number
      t.string :insurance
      t.string :truck_owner
      t.string :rcbookcopy_file_name
      t.string :rcbookcopy_content_type
      t.integer :rcbookcopy_file_size

      t.timestamps
    end
  end

  def self.down
    drop_table :vehicles
  end
end
