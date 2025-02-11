class SavedReportStatistic < ActiveRecord::Base
  belongs_to :saved_report
  #attr_accessible :end_time, :memory_usage, :periodicity, :start_time, :status, :time_taken
end

# == Schema Information
#
# Table name: saved_report_statistics
#
#  id              :integer          not null, primary key
#  saved_report_id :integer
#  periodicity     :string(255)
#  start_time      :datetime
#  end_time        :datetime
#  time_taken      :string(255)
#  status          :string(255)
#  memory_usage    :string(255)
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_saved_report_statistics_on_saved_report_id  (saved_report_id)
#
