class ContractDistance < ActiveRecord::Base
  # stampable
  CONTRACT_ACTUAL_DISTANCE          = 'actual_distance'
  CONTRACT_FACILITY_PAIR_DISTANCE   = 'facility_pair_distance'
  CONTRACT_LATLNG_DISTANCE          = 'lat_lng_distance'
  CONTRACT_GOOGLE_DISTANCE          = 'google_distance'

  CONTRACT_DISTANCE_LIST            = [CONTRACT_ACTUAL_DISTANCE, CONTRACT_FACILITY_PAIR_DISTANCE, CONTRACT_LATLNG_DISTANCE, CONTRACT_GOOGLE_DISTANCE]

  # attr_accessible :contract_id, :added_percentage, :is_checked, :name, :sequence

  validates_numericality_of :sequence, :greater_than => 0, :allow_blank => false, :message => "^Sequence should be a non zero positive number"
  validates_presence_of     :sequence, :messsage => "^Sequence cannot be blank"
  validates_numericality_of :added_percentage, :allow_blank => true, :message => "^Add % should be a numeric value (can be negative)"

  belongs_to                :contract
  
  audited                   :associated_with => :contract, allow_mass_assignment: true, except: [:contract_id]

end

# == Schema Information
#
# Table name: contract_distances
#
#  id               :integer          not null, primary key
#  name             :string(255)
#  contract_id      :integer
#  added_percentage :float
#  sequence         :integer
#  is_checked       :boolean
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
