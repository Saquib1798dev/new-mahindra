class TripSchedule < ActiveRecord::Base
  # stampable
  belongs_to            :origin_facility,      :class_name => 'Facility'
  belongs_to            :destination_facility, :class_name => 'Facility'
  validates_presence_of :origin_facility_id,   :destination_facility_id, :days_of_week
  before_create         :create_company_relationship_between_primary_and_secondary_customers
  before_validation     :set_days_of_week
  attr_accessor         :facility_name
  MONDAY                = [:monday,   'Monday',    '1']
  TUESDAY               = [:tuesday,  'Tuesday',   '2']
  WEDNESDAY             = [:wednesday,'Wednesday', '3']
  THURSDAY              = [:thursday, 'Thursday',  '4']
  FRIDAY                = [:friday,   'Friday',    '5']
  SATURDAY              = [:saturday, 'Saturday',  '6']
  SUNDAY                = [:sunday,   'Sunday',    '7']
  DOW                   = [SUNDAY, MONDAY, TUESDAY, WEDNESDAY, THURSDAY,
                           FRIDAY, SATURDAY]
  ACCESSORS             = DOW.map { |element| element.first}
  attr_accessor         *ACCESSORS

  def readable_days_of_week
    DOW.select { |element| self.days_of_week.match(element[2]) }.map { |element| element[1] }.join(', ')
  end

  DOW.each do |element|
    define_method("#{element[0]}_value") { self.days_of_week.present? && self.days_of_week.match(element[2]) ? true : false }
  end

  def valid_for?(consignor_facility_id, consignee_facility_id, weekday)
	consignor_facility_id == origin_facility_id &&
	consignee_facility_id == destination_facility_id &&
	services_on?(weekday)
  end
  
  def services_on?(weekday)
	weekday = weekday.to_s
	weekday.present? && days_of_week.match(weekday).present?
  end

  private

  def set_days_of_week
    self.days_of_week = ""
    DOW.each do |element|
      if self.send(element[0].to_sym) == 'true'
        self.days_of_week << element[2]
      end
    end
  end

  def create_company_relationship_between_primary_and_secondary_customers
    if origin_facility.present? && destination_facility.present? && origin_facility.company_id != destination_facility.company_id
      cr = CompanyRelationship.find_by_vendor_id_and_customer_id(origin_facility.company_id, destination_facility.company_id)
      if cr.blank?
        CompanyRelationship.create(:vendor_id => origin_facility.company_id, :customer_id => destination_facility.company_id)
      end
    end
  end
end

# == Schema Information
#
# Table name: trip_schedules
#
#  id                      :integer          not null, primary key
#  origin_facility_id      :integer
#  destination_facility_id :integer
#  days_of_week            :string(20)
#  number_of_deliveries    :integer
#  creator_id              :integer
#  updater_id              :integer
#  created_at              :datetime
#  updated_at              :datetime
#  start_time              :string(10)
#  end_time                :string(10)
#
# Indexes
#
#  index_trip_schedules_on_destination_facility_id  (destination_facility_id)
#  index_trip_schedules_on_origin_facility_id       (origin_facility_id)
#
