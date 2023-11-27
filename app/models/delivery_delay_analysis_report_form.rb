class DeliveryDelayAnalysisReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['origin_facility_id', 'destination_facility_id', 'service_id', 'destination_state', 'shipper_id']
  
  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range


  def self.default_form
    DeliveryDelayAnalysisReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                       	:end_date => Time.current.strftime("%B %d, %Y")
                                       	)
  end

end

