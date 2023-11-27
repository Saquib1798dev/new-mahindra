class RenameMessageIdInReceivedMessages < ActiveRecord::Migration
  def self.up
    rename_column :received_messages, :message_id, :message_detail_id
  end

  def self.down
    rename_column :received_messages, :message_details_id, :message_id
  end
end
