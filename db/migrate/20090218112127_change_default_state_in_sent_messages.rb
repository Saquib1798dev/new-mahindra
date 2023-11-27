class ChangeDefaultStateInSentMessages < ActiveRecord::Migration
  def self.up
    change_column_default :sent_messages, :state, "created"
    SentMessage.find(:all).map do |m| 
      m.state = case m.state
                  when "ACTIVE": "created"
                  when "ARCHIVE": "archived"
                  end
      m.save!
    end
  end

  def self.down
    change_column_default :sent_messages, :state, "ACTIVE"
  end
end
