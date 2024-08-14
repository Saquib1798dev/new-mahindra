class PerformanceRating < ActiveRecord::Base
  # stampable
  belongs_to            :company_relationship
  validates_presence_of :parameter

  def percentage
    if requested_count.present? && requested_count > 0
      (fulfilled_count/requested_count.to_f)*100
    end
  end

  def stats
    {:parameter => parameter, :percentage => percentage.try(:round, 2), :fulfilled_count => fulfilled_count, :requested_count => requested_count}
  end

end

# == Schema Information
#
# Table name: performance_ratings
#
#  id                      :integer          not null, primary key
#  company_relationship_id :integer
#  parameter               :string(50)
#  requested_count         :integer
#  fulfilled_count         :integer
#  start_date              :datetime
#  end_date                :datetime
#  creator_id              :integer
#  updater_id              :integer
#  created_at              :datetime
#  updated_at              :datetime
#
# Indexes
#
#  index_performance_ratings_on_company_relationship_id  (company_relationship_id)
#
