class AddSenderFacilityIdInSentMessages < ActiveRecord::Migration
  def self.up
    add_column :sent_messages, :sender_facility_id, :integer
    SentMessage.transaction do
      SentMessage.all.map { |s| s.sender_facility_id = s.sender.facility_id if s.sender; s.save }
    end
    add_index  :sent_messages, :sender_facility_id
  end

  def self.down
    remove_index  :sent_messages, :sender_facility_id
    remove_column :sent_messages, :sender_facility_id
  end
end
