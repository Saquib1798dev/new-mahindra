class RenameNotifiableColumnsInUsers < ActiveRecord::Migration
  def self.up
    rename_column :users, :copy_sms,   :notify_by_sms
    rename_column :users, :copy_email, :notify_by_email
  end

  def self.down
    rename_column :users, :notify_by_sms,   :copy_sms
    rename_column :users, :notify_by_email, :copy_email
  end
end
