class AddStampableColumnsToMessages < ActiveRecord::Migration
  def self.up
    add_column :message_details, :creator_id, :integer
    add_column :message_details, :updater_id, :integer

    add_column :sent_messages, :creator_id, :integer
    add_column :sent_messages, :updater_id, :integer

    add_column :received_messages, :creator_id, :integer
    add_column :received_messages, :updater_id, :integer
  end

  def self.down
    remove_column :message_details, :creator_id
    remove_column :message_details, :updater_id

    remove_column :sent_messages, :creator_id
    remove_column :sent_messages, :updater_id

    remove_column :received_messages, :creator_id
    remove_column :received_messages, :updater_id
  end
end
