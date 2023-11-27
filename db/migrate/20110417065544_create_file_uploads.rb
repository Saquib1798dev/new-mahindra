class CreateFileUploads < ActiveRecord::Migration
  def self.up
    create_table :file_uploads do |t|
      t.string   :document_file_name
      t.string   :document_content_type
      t.integer  :document_file_size
      t.datetime :document_updated_at
      t.string   :action
      t.string   :status, :limit => 15
      t.integer  :shipper_id
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :file_uploads
  end
end
