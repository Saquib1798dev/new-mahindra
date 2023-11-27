#!/usr/bin/env ruby

require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")

puts "**************************"
puts "archiving messages.."
puts "started at #{Time.current}"
LEAD_DAYS_FOR_REMOVE=29
MAX_REMOVE_RECORDS=50000
received_messages = ReceivedMessage.where("state != ?",  'closed').where('created_at < ?', 10.days.ago).includes(:message_detail)
to_be_closed_received_messages = []
to_be_closed_sent_messages     = []
date_now = Time.current.to_date
received_messages.each do |received_message|
  message_detail = received_message.message_detail
  sent_message   = message_detail.try(:sent_message)
  if message_detail.blank? || sent_message.blank?
    to_be_closed_received_messages.push(received_message.id)
  elsif message_detail.is_task && message_detail.closed?
    to_be_closed_received_messages.push(received_message.id)
    to_be_closed_sent_messages.push(sent_message.id) if !sent_message.closed?
  elsif !message_detail.is_task && (date_now - message_detail.created_at.to_date).to_i >= 10
    to_be_closed_received_messages.push(received_message.id)
    to_be_closed_sent_messages.push(sent_message.id) if !sent_message.closed?
  end
end
to_be_closed_received_messages.compact.uniq!
to_be_closed_sent_messages.compact.uniq!
ReceivedMessage.where(:id => to_be_closed_received_messages).update_all(state:'closed', updated_at: Time.now)
SentMessage.where(:id => to_be_closed_sent_messages).update_all(state: 'closed', updated_at: Time.now)

# let us remove anything that has been closed and crossed 30 days
sm_ids = SentMessage.where(state: 'closed').where('updated_at < ?', LEAD_DAYS_FOR_REMOVE.days.ago).order(:id).select(:id).limit(MAX_REMOVE_RECORDS).map(&:id)
md_ids = MessageDetail.where(sent_message_id: sm_ids).select(:id).map(&:id)
ReceivedMessage.transaction do
  ReceivedMessage.where(message_detail_id: md_ids).delete_all
  MessageDetail.where(id: md_ids).delete_all
  SentMessage.where(id: sm_ids).delete_all
end

puts "finished archiving #{to_be_closed_received_messages.size} messages"
puts "received messages ids are [#{to_be_closed_received_messages.join(', ')}]"
puts "sent messages ids are [#{to_be_closed_sent_messages.join(', ')}]"
puts "removed #{sm_ids.size} messages: earliest updated #{SentMessage.where(state: 'closed').order(:id).first.try(:updated_at)}"
puts "ended at #{Time.current}"
puts "**************************"
