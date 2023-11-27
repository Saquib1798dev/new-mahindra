class NotifiableEventsPrivilegeGroup < ActiveRecord::Base
  belongs_to :privilege_group
  belongs_to :notification_master_record 
  audited    :associated_with => :privilege_group, allow_mass_assignment: true, except: [:creator_id, :updater_id]

  #delegate :name, :entity_type, :to => :event_master_record
end

# == Schema Information
#
# Table name: notifiable_events_privilege_groups
#
#  id                            :integer          not null, primary key
#  privilege_group_id            :integer
#  notification_master_record_id :integer
#  created_at                    :datetime         not null
#  updated_at                    :datetime         not null
#
