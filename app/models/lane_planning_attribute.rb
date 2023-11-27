class LanePlanningAttribute < ActiveRecord::Base
  belongs_to  :lane
  belongs_to  :truck_category

  audited associated_with: :lane, allow_mass_assignment: true

  KMS                     = 'kms'
  SHIPX_CLUSTER_ALGORITHM = 'shipx_clustering_algorithm'

  CLUSTER_UOM    = [KMS]
  ALGORITHM_LIST = [SHIPX_CLUSTER_ALGORITHM]

  def self.cluster_uom_list
    CLUSTER_UOM.map { |d| [d.humanize, d] }
  end

  def self.algorithm_list
    ALGORITHM_LIST.map{|al| [al.humanize, al]}
  end

end

# == Schema Information
#
# Table name: lane_planning_attributes
#
#  id                                    :integer          not null, primary key
#  lane_id                               :integer
#  truck_category_id                     :integer
#  cluster_radius                        :integer
#  planning_algorithm                    :string(255)
#  auto_create_trip                      :boolean          default(FALSE)
#  creator_id                            :integer
#  updater_id                            :integer
#  created_at                            :datetime
#  updated_at                            :datetime
#  no_of_vehicles                        :integer
#  compute_trip_distance                 :boolean          default(FALSE)
#  consider_pickup_points_only_consignor :boolean          default(TRUE)
#  consider_drop_points_only_consignee   :boolean          default(TRUE)
#  route_planning_required               :boolean          default(FALSE)
#
