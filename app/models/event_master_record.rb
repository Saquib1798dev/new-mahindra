class EventMasterRecord < ActiveRecord::Base
  include EventTypes
  # stampable
  belongs_to            :notification_master_record
  has_many              :events
  validates_presence_of :entity_type, :name
  scope :for_ui, -> { where(is_selectable_from_ui: true) }
  scope :sequence, -> { order(:sequence_number) }
  scope :selectable_by_type, ->(t) { where(entity_type: t).for_ui.sequence }

  def humanized_name
    name.present? && name.humanize || ""
  end

  def self.get_event_types_for_entity(entity = nil)
    retuen [] unless entity.present?
    self.where(entity_type: entity).where('name != ?', Event::GENERAL).map { |em| [em.humanized_name, em.name] }
  end

  def self.taskable_event_types
    self.where('name != ?', Event::GENERAL).where(entity_type: TaskRule::SUPPORTED_ENTITIES).sort_by(&:entity_type).map { |em| ["#{em.entity_type}.#{em.name.capitalize.classify}", "#{em.entity_type}.#{em.name}"] }.uniq
  end
end

# == Schema Information
#
# Table name: event_master_records
#
#  id                            :integer          not null, primary key
#  name                          :string(50)
#  entity_type                   :string(50)
#  sequence_number               :integer
#  is_selectable_from_ui         :boolean          default(TRUE)
#  notification_master_record_id :integer
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime
#  updated_at                    :datetime
#
# Indexes
#
#  index_event_master_records_on_entity_type  (entity_type)
#  index_event_master_records_on_id           (id)
#
