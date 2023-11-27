class AddDefaultsToMessageTypes < ActiveRecord::Migration
  def self.up
    change_column_default :message_details, :message_type, "USER"
    change_column_default :sent_messages, :state, "ACTIVE"
    change_column_default :received_messages, :state, "NEW"
  end

  def self.down
  end
end
