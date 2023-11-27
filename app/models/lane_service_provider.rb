class LaneServiceProvider < ActiveRecord::Base
    audited allow_mass_assignment: true
    has_associated_audits

    belongs_to  :lane
    belongs_to  :service_provider
    validates   :service_provider_id, :presence => true
    validates_uniqueness_of :lane_id, :scope => [:service_provider_id], message: '^Service Provider is already taken'

end

# == Schema Information
#
# Table name: lane_service_providers
#
#  id                  :integer          not null, primary key
#  lane_id             :integer
#  service_provider_id :integer
#  priority            :integer          default(9999)
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  creator_id          :integer
#  updater_id          :integer
#
