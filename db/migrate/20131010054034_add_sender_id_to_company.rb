class AddSenderIdToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :sms_sender_id, :string,  :limit => 6
  end

  def self.down
    remove_column :companies, :sms_sender_id
  end
end
