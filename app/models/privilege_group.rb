class PrivilegeGroup < ActiveRecord::Base
  # stampable
  audited                       :allow_mass_assignment => true, except: [:creator_id, :updater_id]
  has_associated_audits
  belongs_to :company
  has_many   :subscribed_privileges, :dependent => :destroy
  has_one    :message_types, class_name: 'MessageTypesPrivilegeGroup'
  has_many    :event_types, class_name: 'EventTypesPrivilegeGroup'
  has_many   :notifiable_events, class_name: 'NotifiableEventsPrivilegeGroup'
  validates_presence_of :company_id, :name
  validates_uniqueness_of     :name, scope: [:company_id],case_sensitive: false, message: '^PrivilegeGroup name must be unique'

  def build_privilege_subscriptions
    if subscribed_privileges.empty? # ie, called for the very first time
      self.company.subscribed_company_privileges.map do |c|
        self.subscribed_privileges.build(:privilege_id => c.company_privilege_id,
                                         :privilege_type => 'CompanyPrivilege',
                                         :is_subscribed => false)
      end
      self.company.custom_privileges.map do |c| 
        self.subscribed_privileges.build(:privilege_id => c.id,
                                         :privilege_type => 'CustomPrivilege',
                                         :is_subscribed => false)
      end
    else
      all_company_privilege_ids = self.company.subscribed_company_privileges.map { |c|  {:privilege_type => 'CompanyPrivilege',  :privilege_id => c.company_privilege_id }}
      all_custom_privilege_ids      = self.company.custom_privileges.map { |c| { :privilege_type => 'CustomPrivilege',  :privilege_id => c.id}}    
      subscribed_privilege_ids = subscribed_privileges.map { |s| { :privilege_type => s.privilege_type, :privilege_id => s.privilege_id }}
      remaining_privilege_ids  = all_company_privilege_ids + all_custom_privilege_ids - subscribed_privilege_ids
      remaining_privilege_ids.each do |r|
        self.subscribed_privileges.build(:privilege_id => r[:privilege_id], :privilege_type => r[:privilege_type],  :is_subscribed => false )
      end
    end
    subscribed_privileges.map { |s| s.is_subscribed = s.new_record? ? false : true; s }.sort_by(&:privilege_id)
  end

  def privilege_symbols
    PrivilegeGroup.cache_fetch(expires_in=12.hours, privilege_symbols_cache_key) do 
      privilege_records  = subscribed_privileges.includes(:privilege)
      privilege_symbols = privilege_records.map { |p| p.name }.sort
    end
  end

  def privilege_symbols_cache_key
    "PrivilegeGroup-#{id}-#{Digest::MD5.hexdigest(company&.company_privilege_symbols.to_s)}"
  end

  def privilege_symbols_clear_cache
    PrivilegeGroup.cache_delete("privilege_symbols", privilege_symbols_cache_key, self)
    true #Always return true
  end

  def update_privilege_subscriptions(params)
    self.message_types || self.build_message_types
    self.message_types.message_types_list = params[:message_types]
    self.message_types.save!

    privilege_symbols_clear_cache

    create_event_params = params[:create_event_types].presence || []
    view_event_params = params[:view_event_types].presence || []
    notifiable_event_params = params[:notifiable_event_types] || []
    to_destroy = self.event_types.select{|a| !EventTypesPrivilegeGroup.has_privilege?(Company.find_by_id(params[:current_company_id]), a.entity_type)}.uniq
    to_destroy.each do |e|
      e.destroy
    end
    
    view_event_params.each do |key, val| 
      self.event_types || self.build_event_types
      existing = EventTypesPrivilegeGroup.find_by_event_master_record_id_and_privilege_group_id(val["event_master_id"], self.id)
      unless !existing.blank?
        if val["can_view"] == "1" 
          a = self.event_types.new
          a.event_master_record_id = val["event_master_id"]
          a.can_create = false
          a.save!
        end
      else 
        if val["can_view"] == "0"
          # Destroying now. If it comes again in can_create, it will be created there.
          existing.destroy
        elsif val["can_view"] == "1" and existing.can_create
          # updating now to false. If it comes again in can_create, it will be updated again.
          existing.update_attribute( "can_create", false)
        end
      end
    end

    create_event_params.each do |key, val| 
      self.event_types || self.build_event_types
      existing = EventTypesPrivilegeGroup.find_by_event_master_record_id_and_privilege_group_id(val["event_master_id"], self.id)
      unless !existing.blank?
        if val["can_create"] == "1"
          a = self.event_types.new
          a.event_master_record_id = val["event_master_id"]
          a.can_create = true
          a.save!
        end
      else 
        if val["can_create"] == "0" and existing.can_create
          existing.update_attribute("can_create", false)
        elsif val["can_create"] == "1" and !existing.can_create
          existing.update_attribute("can_create", true)
        end
      end
    end

    notifiable_event_params.each do |key, val|
      self.notifiable_events || self.build_notifiable_events
      existing = NotifiableEventsPrivilegeGroup.find_by_notification_master_record_id_and_privilege_group_id(val["notification_master_record_id"], self.id)
      unless !existing.blank?
        if val["can_notify"] == "1"
          a = self.notifiable_events.new
          a.notification_master_record_id = val["notification_master_record_id"]
          a.save!
        end
      else
        existing.destroy if val["can_notify"] == "0"
      end
    end
=begin
    event_params.each do |key, val|
      self.event_types || self.build_event_types
      existing = EventTypesPrivilegeGroup.find_by_event_master_record_id_and_privilege_group_id(val["event_master_id"], self.id)
      unless !existing.blank?
        if val["can_view"] == "1" && val["can_create"] == "1"
          a = self.event_types.new
          a.event_master_record_id = val["event_master_id"]
          a.can_create = true
          a.save!
        elsif val["can_view"] == "1" && val["can_create"] == "0"
          a = self.event_types.new
          a.event_master_record_id = val["event_master_id"]
          a.save!
        end
      else
        if val["can_view"] == "0"
          existing.destroy
        elsif val["can_view"] == "1" && val["can_create"] == "0"
          existing.update_attribute("can_create", false)
        elsif val["can_view"] == "1" && val["can_create"] == "1"
          existing.update_attribute("can_create", true)
        end
      end
    end
=end
    privileges_params = params[:privilege_subscriptions_attributes]
    to_be_created     = privileges_params.select { |k, v| v["is_new_record"] == "true" && v["is_subscribed"] == "true" }
    to_be_deleted     = privileges_params.select { |k, v| v["is_new_record"] == "false" && v["is_subscribed"] == "false" }
    flag              = true
    PrivilegeGroup.transaction do
      to_be_created.each do |key, value|
        unless subscribed_privileges.where(privilege_id: value[:privilege_id].to_i, privilege_type: value[:privilege_type]).exists?
          flag = self.subscribed_privileges.create!(value) && flag 
        end
      end
      to_be_deleted.each do |key, value|
        scp = self.subscribed_privileges.find_by_id(value['id'].to_i)
        if scp.present?
          flag = scp.destroy && flag
        end
      end
    end
    flag
  end

end

# == Schema Information
#
# Table name: privilege_groups
#
#  id         :integer          not null, primary key
#  company_id :integer
#  name       :string(255)
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_privilege_groups_on_company_id  (company_id)
