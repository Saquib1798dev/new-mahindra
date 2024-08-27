class MessageDetail < ActiveRecord::Base
  include AASM
  stampable

  MESSAGE_TYPES               = CategoryCode.codes_for(SHIPX_MESSAGE_TYPE_LIST)
  USER_ALLOWED_MESSAGE_TYPES  = CategoryCode.codes_for(USER_ALLOWED_SHIPX_MESSAGE_TYPE_LIST)


  # Special Message Types with business logic attached to them
  GENERAL                     = 'GENERAL'
  DOCUMENT_PREPARATION        = 'DOCUMENT_PREPARATION'
  PACKING                     = 'PACKING'
  OPERATION_EXCEPTIONS        = 'OPERATION_EXCEPTIONS'
  FREIGHT_RATING_EXCEPTIONS   = 'FREIGHT_RATING_EXCEPTIONS'
  IMPORT_EXCEPTIONS           = 'IMPORT_EXCEPTIONS'
  INVOICE_ACTION_REQUIRED     = 'INVOICE_ACTION_REQUIRED'
  FUEL_CHARGE_CHANGE          = 'FUEL_CHARGE_CHANGE'

  TASK_ONLY_MESSAGE_TYPES     = [INVOICE_ACTION_REQUIRED]

  #attr_accessible            :subject, :body, :sender, :recipient
  attr_accessible             :subject, :body, :sender, :recipient, :sender_id, :recipient_id, :message_type, :is_task

  belongs_to                  :messageable,       :polymorphic => true
  belongs_to                  :sent_message
  belongs_to                  :state_updater,     :class_name  => 'User'
  has_one                     :sender,            :through     => :sent_message
  has_many                    :received_messages
  has_many                    :recipients,        :through     => :received_messages
  
  validates_presence_of       :subject
  validates_presence_of       :body
  validates_inclusion_of      :creation_type,    :in => ['USER', 'SYSTEM']
  validates_inclusion_of      :message_type,     :in => MESSAGE_TYPES
  validate                    :parent_object
  attr_accessor               :recipient_id, :sender_id
  before_validation           :set_message_type_if_empty, :on => :create
  before_validation           :set_task_if_required, :on => :create
  #before_save                 :set_state_updates
  scope   :active, where('state != ?', 'closed')
  scope   :for_type, lambda { |type| where(message_type: type) }

  aasm :column => :state do
    state          :created, :initial => true
    state          :started
    state          :closed
  
    event          :start do
      transitions       :from => [:created],  :to => :started
    end
    event          :close do
      transitions       :from => [:created, :started],  :to => :closed
    end
  end

  def sender=(user)
    self.build_sent_message
    self.sent_message.sender = user
  end

  def sender_id=(user_id)
    self.build_sent_message
    self.sent_message.sender_id = user_id
  end

  def recipient=(facility)
    self.received_messages << ReceivedMessage.new(:recipient => facility)
  rescue
    errors.add(:recipient, 'is not valid')
  end

  def recipient_id=(facility_id)
    self.received_messages << ReceivedMessage.new(:recipient_id => facility_id)
  rescue
    errors.add(:recipient, 'is not valid')
  end

  def recipient?(facility_id)
    recipient_facility_ids.include?(facility_id)
  end

  def recipients=(facility_ids)
    facility_ids.map { |f_id| self.recipient_id = f_id }
  end

  def sender
    if @sender.blank? && sent_message.present?
      @sender = sent_message.sender
    end
    @sender
  end

  def sender_company_id
    sent_by = sender
    if @sender_company_id.blank? && sent_by.present?
      @sender_company_id = sent_by.employed_by.id
    end
    @sender_company_id
  end

  def recipient_facility_ids
    @recipient_facility_ids ||= received_messages.map { |r| r.recipient_id }
  end

  def recipient_facilities
    #@recipient_facilities ||= Facility.find(:all, :conditions => ["id in (?)", recipient_facility_ids])
    @recipient_facilities ||= received_messages.map { |r| r.recipient }
  end

  def recipient_company_ids
    @recipient_company_ids ||= recipient_facilities.map { |r| r.try(:company_id) }.uniq
  end

  def recipient_names(current_company_id=nil)
    @recipient_names ||= recipient_facilities.map { |r| r.try(:full_name) }.uniq.join('; ')
  end

  def visible_to?(company_id)
    company_id == sender_company_id || recipient_company_ids.include?(company_id)
  end

  def yank_and_archiveable?(current_user)
    recipient_facility_ids.include?(current_user.facility_id)
  end

  def actionable?(current_user)
    recipient_facility_ids.include?(current_user.facility_id)
  end

  def received_message_for(current_user)
    #received_messages.find_by_recipient_id(current_user.facility_id)
    # NOTE find_by method fires a sql query, assuming I have preloaded received_messages
    received_messages.select { |r| r.recipient_id == current_user.facility_id }.first
  end


  def self.recipient_list(messageable_obj, current_company_id=nil, msg_vendor=true, msg_customer=true)
    if messageable_obj.is_a?(User)
      current_company = messageable_obj.employed_by
      company_ids = company_ids_based_on_privilege(msg_vendor, msg_customer, current_company)
      f_array = Facility.where(:company_id => company_ids, :is_primary => true).all
    elsif messageable_obj.is_a?(Inventory)
      f_array = messageable_obj.message_recipient_list(current_company_id)
    elsif messageable_obj.is_a?(Request)
      company_ids = messageable_obj.customer_ids

      if messageable_obj.is_booked
        if company_ids.include?(current_company_id) 
          applicable_responses = messageable_obj.booked_responses
        else
          applicable_responses = messageable_obj.booked_responses.select { |response| (response.service_provider_id == current_company_id) || (current_company_id.present? && (response.mediator_id == current_company_id)) } 
        end
      else
        if company_ids.include?(current_company_id)
          applicable_responses = messageable_obj.responses
        else 
          applicable_responses = messageable_obj.responses.select { |response| (response.service_provider_id == current_company_id) || (current_company_id.present? && (response.mediator_id == current_company_id)) }
        end
      end

      applicable_responses.each do |response| 
        company_ids.push(response.service_provider_id)  
        company_ids.push(response.mediator_id) if response.mediator_id.present?
      end

      company_ids = company_ids.reject(&:nil?).uniq

      f_array     = Facility.where(:company_id => company_ids, :is_primary => true).all
      f_array     = (f_array +  messageable_obj.all_facilities(current_company_id)).reject(&:blank?).flatten.uniq
    elsif messageable_obj.is_a?(TransportOrder)
      current_company = Company.find(current_company_id)
      company_ids = [messageable_obj.consignor_company_id, messageable_obj.consignee_company_id, 
                      messageable_obj.shipper_id, messageable_obj.service_provider_id].reject(&:nil?).flatten.uniq
      company_ids_to_consider = company_ids_based_on_privilege(msg_vendor, msg_customer, current_company)
      company_ids = company_ids.select{|cid| company_ids_to_consider.include?(cid)}
      f_array     = Facility.where(:company_id => company_ids, :is_primary => true).all
      f_array     = (f_array +  messageable_obj.all_facilities.collect{|f| f if company_ids.include?f.company_id}).reject(&:blank?).flatten.uniq
    else
      f_array = []
    end
    f_array.map { |f| [f.full_name, f.id] }
  end

  def self.company_ids_based_on_privilege(msg_v, msg_c, c_company)
    company_ids = [c_company.id]
    company_ids += c_company.vendor_ids if msg_v
    company_ids += c_company.primary_customer_ids if msg_c
    company_ids.compact.uniq
  end

  def self.message_type_list
    USER_ALLOWED_MESSAGE_TYPES.map { |m| [m, TASK_ONLY_MESSAGE_TYPES.include?(m)] }
  end

  def last_updated_by
    (self.state_updater || self.updater).try(:name)
  end

  def last_updated_at
    state_updated_at || updated_at
  end

  def messageable_type_value
    @messageable_type_value ||= messageable.class.name.try(:underscore)
  end

  def display_body
    sanitize? ? body : body.gsub(/\n/, '<br/>').html_safe  #Safe -- only for system generated messages
  end

  def sanitize?
    creation_type == "USER"
  end

  protected

  def parent_object
    if messageable_type.blank? || messageable_id.blank?
      errors.add(:base, 'A message must belong to an object')
    end
  end

  def set_message_type_if_empty
    self.message_type = GENERAL if message_type.blank?
  end

  def set_task_if_required
    self.is_task = true if message_type.present? && TASK_ONLY_MESSAGE_TYPES.include?(message_type)
  end

  def set_state_updates
    if state_changed? || true
      self.state_updater_id = self.updater_id
      self.state_updated_at = Time.current
    end
  end
end

# == Schema Information
#
# Table name: message_details
#
#  id               :integer          not null, primary key
#  subject          :string(255)
#  body             :text
#  creation_type    :string(10)       default("USER")
#  messageable_type :string(255)
#  messageable_id   :integer
#  created_at       :datetime
#  updated_at       :datetime
#  creator_id       :integer
#  updater_id       :integer
#  sent_message_id  :integer
#  message_type     :string(30)
#  is_task          :boolean
#  state            :string(15)
#  state_updater_id :integer
#  state_updated_at :datetime
#
# Indexes
#
#  index_message_details_on_messageable_id_and_messageable_type  (messageable_id,messageable_type)
#  index_message_details_on_sent_message_id                      (sent_message_id)
#
