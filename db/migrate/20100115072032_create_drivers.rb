class CreateDrivers < ActiveRecord::Migration
  def self.up
    create_table :drivers do |t|
      t.string  :name, :limit => 100
      t.string  :mobile_number, :limit => 20
      t.string  :license
      t.string  :licensecopy_file_name
      t.string  :licensecopy_content_type
      t.integer :licensecopy_file_size
      t.timestamps
    end
  end

  def self.down
    drop_table :drivers
  end
end
