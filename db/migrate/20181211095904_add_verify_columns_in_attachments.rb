class AddVerifyColumnsInAttachments < ActiveRecord::Migration
  def up
    add_column :attachments, :is_verified, :boolean, default: false unless column_exists?(:attachments, :is_verified)
    add_column :attachments, :verified_by, :string unless column_exists?(:attachments, :verified_by)
  end

  def down
    remove_column :attachments, :is_verified if column_exists?(:attachments, :is_verified)
    remove_column :attachments, :verified_by if column_exists?(:attachments, :verified_by)
  end
end
