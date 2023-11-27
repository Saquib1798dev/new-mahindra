class MessageDetailShouldHaveBelongsToRelationToSentMessage < ActiveRecord::Migration
  def self.up
    add_column :message_details, :sent_message_id, :integer
    remove_column :sent_messages, :message_detail_id
  end

  def self.down
    remove_column :message_details, :sent_message_id
    add_column :sent_messages, :message_detail_id, :integer
  end
end
