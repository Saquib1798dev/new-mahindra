class RequestStatusReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['date_type', 'service_provider_id',
                          'report_format', 'shipper_id', 'status_created', 'status_assigned', 'status_consignments_created', 'status_closed' ]

  CREATED_DATE            = 'created_date'
  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DATE_TYPE_OPTIONS       = [CREATED_DATE,READY_FOR_PICKUP_DATE]

  attr_accessor           *ATTRIBUTES
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validates_presence_of   :shipper_id, :message => '^Shipper should be selected'
  validate                :start_date_and_end_date_should_be_in_range
  validate                :applicable_status_for_service_provider, :if => Proc.new{|f| f.service_provider_id.present?}
  validate                :at_least_one_status_should_be_selected


  def self.default_form
    RequestStatusReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                            :end_date => Time.current.strftime("%B %d, %Y"),
                            :report_format => HTML_FORMAT,
                            :selected_columns => RequestStatusReport::REPORT_ATTRIBUTES,
                            :sort_1_column => RequestStatusReport::REQUEST_NUMBER,
                            :sort_1_order => 'asc')
  end

  private
  def applicable_status_for_service_provider
    if status_created == 'true'
      errors.add(:base, "Service Provider cannot be selected when the Request Status is Created")
    end
  end

  def at_least_one_status_should_be_selected
    unless [@status_created, @status_assigned, @status_consignments_created, @status_closed].include?('true')
      errors.add(:base, "At least one value to be selected for Request Status")
    end
  end

end
