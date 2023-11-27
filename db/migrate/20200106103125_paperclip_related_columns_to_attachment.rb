class PaperclipRelatedColumnsToAttachment < ActiveRecord::Migration
  def up
    add_column :attachments, :paperclip_tag, :string unless column_exists?(:attachments, :paperclip_tag)
    add_column :attachments, :shipx_customer_id, :integer unless column_exists?(:attachments, :shipx_customer_id)
  end

  def down
    remove_column :attachments, :paperclip_tag if column_exists?(:attachments, :paperclip_tag)
    remove_column :attachments, :shipx_customer_id if column_exists?(:attachments, :shipx_customer_id)
  end
end

