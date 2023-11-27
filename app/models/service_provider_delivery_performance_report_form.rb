class ServiceProviderDeliveryPerformanceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['origin_facility_id', 'destination_facility_id', 'service_id', 'group_by_destination_state', 'date_type']

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :validate_group_by_destination_state


  def self.default_form
    ServiceProviderDeliveryPerformanceReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                                     :end_date => Time.current.strftime("%B %d, %Y"),
                                                     :date_type =>  DeliveryPerformanceConsignmentList::DELIVERY_DATE
                                                     )
  end

  def validate_group_by_destination_state
    if group_by_destination_state == 'yes' && origin_facility_id.blank?
      errors.add(:base, "Please select Current Facility")
    end
  end

end

