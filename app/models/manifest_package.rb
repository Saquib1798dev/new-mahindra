class ManifestPackage < ActiveRecord::Base
  belongs_to :manifest_lr
  belongs_to :loader, class_name: 'User'
  belongs_to :loading_facility, class_name: 'Facility'
  belongs_to :unloader, class_name: 'User'
  belongs_to :unloading_facility, class_name: 'Facility'

  validates_uniqueness_of :label, scope: :manifest_lr_id # adding new validation please check load & unload_all_packages & method in manifest model senthil 
  validates_presence_of :manifest_lr_id
  validates_presence_of :loader_id, :loading_facility_id, if: Proc.new { |p| p.loaded_at.present? }
  validates_presence_of :unloader_id, :unloading_facility_id, if: Proc.new { |p| p.unloaded_at.present? }

  def loaded?
    loaded_at.present? && loading_facility_id.present?
  end

  def unloaded?
    unloaded_at.present? && unloading_facility_id.present?
  end
end

# == Schema Information
#
# Table name: manifest_packages
#
#  id                    :integer          not null, primary key
#  label                 :string(255)
#  manifest_lr_id        :integer
#  loaded_at             :datetime
#  loader_id             :integer
#  loading_facility_id   :integer
#  unloaded_at           :datetime
#  unloader_id           :integer
#  unloading_facility_id :integer
#  created_at            :datetime
#  updated_at            :datetime
#
# Indexes
#
#  index_manifest_packages_on_manifest_lr_id  (manifest_lr_id)
#
