class RenameIsAdminToIsManagementInUsers < ActiveRecord::Migration
  def self.up
    rename_column :users, :is_admin, :is_management
  end

  def self.down
    rename_column :users, :is_management, :is_admin
  end
end
