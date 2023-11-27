class AddEmailSenderIdToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :email_notification_sender_id, :string, :limit => 255
  end

  def self.down
    remove_column :companies, :email_notification_sender_id
  end
end
