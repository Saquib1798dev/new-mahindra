class AddTimestampToApiMetadata < ActiveRecord::Migration
  def self.up # Or `def up` in 3.1
    change_table :api_metadata do |t|
      t.timestamps
      t.userstamps
    end
  end
  def self.down
    remove_column :api_metadata, :created_at
    remove_column :api_metadata, :updated_at
  end
end
