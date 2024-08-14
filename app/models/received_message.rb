class ReceivedMessage < ActiveRecord::Base
  include AASM
  # stampable

  belongs_to          :message_detail
  belongs_to          :recipient,     :class_name => 'Facility'
  belongs_to          :yanker,        :class_name => 'User'

  aasm :column => :state do
    state          :created, :initial => :created
    state          :opened
    state          :yanked
    state          :closed
  
    event          :open do
      transitions       :from => [:created, :closed],         :to => :opened
    end
    event          :yank do
      transitions       :from => [:created, :opened],         :to => :yanked
    end
    event          :release do
      transitions       :from => [:yanked],                   :to => :opened
    end
    event          :close do
      transitions       :from => [:created, :opened, :yanked],:to => :closed
    end
  end

#  acts_as_xapian :texts =>  [:message_type, :task_status, :task_or_message, :inbox_or_outbox, :sender_name],
#                 :terms =>  [[:recipient_id_to_s, "R", "recipient"]]

  def message_type
    message_detail.present? ? message_detail.message_type.try(:humanize) : MessageDetail::GENERAL
  end

  def task_status
    message_detail.present? && message_detail.is_task? ? message_detail.state : ''
  end

  def task_or_message
    message_detail.present? && message_detail.is_task ? 'task'  : 'message'
  end

  def inbox_or_outbox
    'inbox'
  end

  def sender_name
    "#{message_detail.try(:sender).try(:name)} #{message_detail.try(:sent_message).try(:sender_facility).try(:full_name)}"
  end

  def recipient_id_to_s
    recipient_id.to_s
  end
end

# == Schema Information
#
# Table name: received_messages
#
#  id                :integer          not null, primary key
#  message_detail_id :integer
#  state             :string(10)       default("created")
#  recipient_id      :integer
#  created_at        :datetime
#  updated_at        :datetime
#  creator_id        :integer
#  updater_id        :integer
#  yanker_id         :integer
#  sms_sent_at       :datetime
#
# Indexes
#
#  index_received_messages_on_message_detail_id       (message_detail_id)
#  index_received_messages_on_recipient_id_and_state  (recipient_id,state)
#
