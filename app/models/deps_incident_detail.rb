class DepsIncidentDetail < ActiveRecord::Base
  # attr_accessible :title, :body
  before_validation :trim_packagelabel_whitespace, if: Proc.new {|d| d.package_label_changed? }

  private

  def trim_packagelabel_whitespace
    self.package_label&.strip!
  end
end

# == Schema Information
#
# Table name: deps_incident_details
#
#  id                     :integer          not null, primary key
#  deps_incident_id       :integer
#  package_label          :string(255)
#  is_new_label_generated :boolean          default(FALSE)
#  notes                  :text
#  creator_id             :integer
#  updater_id             :integer
#  created_at             :datetime         not null
#  updated_at             :datetime         not null
#
# Indexes
#
#  index_deps_incident_details_on_deps_incident_id  (deps_incident_id)
#  index_deps_incident_details_on_package_label     (package_label)
#
