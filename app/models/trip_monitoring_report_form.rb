class TripMonitoringReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'current_location', 'date_difference', 'is_pickup_lane', 'is_line_haul_lane', 'is_delivery_lane', 'report_format', 'service_provider_id']

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range

  def self.default_form
    TripMonitoringReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                                  :end_date => Time.current.strftime("%B %d, %Y"),
                                  :report_format => HTML_FORMAT,
                                 )
  end


end

