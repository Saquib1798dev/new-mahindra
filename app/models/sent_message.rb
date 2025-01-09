class SentMessage < ActiveRecord::Base
  include AASM
  # stampable

  has_one             :message_detail
  belongs_to          :sender,          :class_name => 'User'
  belongs_to          :sender_facility, :class_name => 'Facility'

  before_create       :set_sender_facility

  aasm :column => :state do
    state          :created, :initial => true
    state          :closed
  
    event          :close do
      transitions       :from => :created, :to => :closed
    end
  end

  # acts_as_xapian :texts =>  [:message_type, :task_status, :task_or_message, :inbox_or_outbox, :recipient_names],
  #               :terms =>  [[:sender_facility_id_to_s, "S", "sender"]]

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
    'outbox'
  end

  def recipient_names
    message_detail.present? ? message_detail.recipient_names : ''
  end

  def sender_facility_id_to_s
    sender_facility_id.to_s
  end

  private

  def set_sender_facility
    self.sender_facility_id = sender.facility_id if sender_facility_id.blank? && sender_id.present?
  end
end

# == Schema Information
#
# Table name: sent_messages
#
#  id                 :integer          not null, primary key
#  state              :string(10)       default("created")
#  sender_id          :integer
#  created_at         :datetime
#  updated_at         :datetime
#  creator_id         :integer
#  updater_id         :integer
#  sender_facility_id :integer
#
# Indexes
#
#  index_sent_messages_on_sender_facility_id  (sender_facility_id)
#  index_sent_messages_on_sender_id           (sender_id)
#
