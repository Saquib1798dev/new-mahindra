class AddSmsFlagToReceivedMessages < ActiveRecord::Migration
  def self.up
    add_column :received_messages, :sms_sent_at, :datetime
  end

  def self.down
    remove_column :received_messages, :sms_sent_at
  end
end
