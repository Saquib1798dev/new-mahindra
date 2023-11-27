class ChangeDefaultStateForReceivedMessages < ActiveRecord::Migration
  def self.up
    change_column_default :received_messages, :state, "created"
    ReceivedMessage.find(:all).map do |m|
      m.state = case m.state
                  when "NEW": "created"
                  when "OPENED": "opened"
                  when "ARCHIVED": "closed"
                  end
      m.save!
    end
  end

  def self.down
    change_column_default :received_messages, :state, "NEW"
  end
end
