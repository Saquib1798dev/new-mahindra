class TripSchedulePerformanceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['service_provider', 'manifest_route', 'origin', 'origin_is_user_location', 'stops', 'vehicle_type', 'vehicle_no',
                                                     'report_format', 'current_company_id' ]


  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns


  def self.default_form
    TripSchedulePerformanceReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                          :end_date => Time.current.strftime("%B %d, %Y"),
                                          :report_format => HTML_FORMAT,
                                          :selected_columns => TripSchedulePerformanceReport::SELECTED_ATTRIBUTES)
  end

end

