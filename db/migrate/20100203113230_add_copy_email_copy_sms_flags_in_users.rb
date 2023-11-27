class AddCopyEmailCopySmsFlagsInUsers < ActiveRecord::Migration
  def self.up
    add_column :users, :copy_email, :boolean, :default => false
    add_column :users, :copy_sms, :boolean, :default => false
  end

  def self.down
    remove_column :users, :copy_email
    remove_column :users, :copy_sms
  end
end
