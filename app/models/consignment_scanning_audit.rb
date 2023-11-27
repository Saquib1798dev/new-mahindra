class ConsignmentScanningAudit < ActiveRecord::Base
  # attr_accessible :title, :body
  belongs_to :user
  belongs_to :manifest
  belongs_to :lr
  belongs_to :facility
  belongs_to :planned_stop

  STATUS_CORRECT_SCAN             = 'correct_scan'
  STATUS_WRONG_LOCATION_SCAN      = 'wrong_location_scan'
  STATUS_WRONG_TRIP_SCAN          = 'wrong_trip_scan'
  STATUS_MISSED_SCAN              = 'missed_scan'

  def is_correct_scan?
    status == STATUS_CORRECT_SCAN
  end

  def is_missed_scan?
    status == STATUS_MISSED_SCAN
  end 

  def is_wrong_trip_scan?
    status == STATUS_WRONG_TRIP_SCAN
  end

  def is_wrong_location_scan?
    status == STATUS_WRONG_LOCATION_SCAN
  end
  
  def scanned_at_facility_name
    @facility_name ||= Facility.find_by_id(scanned_at_facility).present? ? Facility.find_by_id(scanned_at_facility)&.name : nil
  end 

end

# == Schema Information
#
# Table name: consignment_scanning_audits
#
#  id                   :integer          not null, primary key
#  lr_id                :integer
#  manifest_id          :integer
#  original_manifest_id :integer
#  manifest_stop_id     :integer
#  user_id              :integer
#  scanned_at_facility  :integer
#  scanned_time         :datetime
#  status               :string(255)
#  creator_id           :integer
#  updater_id           :integer
#  created_at           :datetime         not null
#  updated_at           :datetime         not null
#
