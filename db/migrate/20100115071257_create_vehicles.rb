class CreateVehicles < ActiveRecord::Migration
  def self.up
    create_table :vehicles do |t|
      t.string  :registration_number, :limit => 20
      t.string  :owners_name, :limit => 100
      t.string  :permit_number, :limit => 50
      t.string  :chasis_number, :limit => 50
      t.string  :insurance_number, :limit => 50
      t.string  :insurancecopy_file_name
      t.string  :insurancecopy_content_type
      t.integer :insurancecopy_file_size
      t.string  :rcbookcopy_file_name
      t.string  :rcbookcopy_content_type
      t.integer :rcbookcopy_file_size
      t.string  :vehicle_category
      t.integer :creator_id
      t.integer :updater_id
      t.timestamps
    end
  end

  def self.down
    drop_table :vehicles
  end
end
