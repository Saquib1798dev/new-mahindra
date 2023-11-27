class AddAttachmentToLr < ActiveRecord::Migration
  def self.up
    add_column :lrs, :scanned_file_name, :string # Original filename
    add_column :lrs, :scanned_content_type, :string # Mime type
    add_column :lrs, :scanned_file_size, :integer # File size in bytes
    add_column :lrs, :scanned_updated_at, :datetime
  end

  def self.down
    remove_column :lrs, :scanned_file_name
    remove_column :lrs, :scanned_content_type
    remove_column :lrs, :scanned_file_size
    remove_column :lrs, :scanned_updated_at
  end
end
