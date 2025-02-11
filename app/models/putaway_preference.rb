class PutawayPreference < ActiveRecord::Base
  # stampable

  belongs_to  :facility
  belongs_to  :storage_category,    :class_name => 'CategoryCode'

  validates_presence_of   :facility_id, :storage_category_id, :priority, :zone
  validate                :has_valid_zone
  validate                :has_valid_storage_category

  private
  def has_valid_storage_category
    errors.add(:storage_category_id, "^Invalid storage category") if storage_category_id.present? && (storage_category.blank? || storage_category.category != STORAGE_CODE)
  end

  def has_valid_zone
    errors.add(:zone, "^Invalid Zone") if zone.present? && facility.present? && facility.zones.where(zone: zone).blank?
  end

end

# == Schema Information
#
# Table name: putaway_preferences
#
#  id                  :integer          not null, primary key
#  facility_id         :integer
#  storage_category_id :integer
#  priority            :integer
#  zone                :string(64)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#
