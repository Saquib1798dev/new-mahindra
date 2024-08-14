class StaticRoute < ActiveRecord::Base
  # stampable
  belongs_to                    :lane
  has_many                      :stop_sequences, :dependent => :destroy
  #validates_presence_of         :name, :lane_id
  attr_accessor                 :to_be_created
  accepts_nested_attributes_for :stop_sequences, :allow_destroy => true,
                                :reject_if => proc { |attrs| attrs[:id].blank? && (attrs['position'].blank? || attrs['facility_id'].blank?) }

  def sorted_stop_sequences
    stop_sequences.sort_by(&:position)
  end
end

# == Schema Information
#
# Table name: static_routes
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  lane_id    :integer
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime
#  updated_at :datetime
#
# Indexes
#
#  index_static_routes_on_lane_id  (lane_id)
#
