class RenameNameToAttachmentTypeInAttachments < ActiveRecord::Migration
  def self.up
    remove_column :attachments, :name
  end

  def self.down
    add_column :attachments, :name, :string
  end
end
