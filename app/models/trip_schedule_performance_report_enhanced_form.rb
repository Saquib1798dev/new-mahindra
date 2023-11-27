class TripSchedulePerformanceReportEnhancedForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['service_provider', 'manifest_route', 'origin', 'origin_is_user_location',
                                                     'stop', 'vehicle_type', 'vehicle_no', 'report_format','trip_status',
                                                     'current_company_id', 'pickup_lane_type', 'line_haul_lane_type', 'feeder_lane_type', 
                                                     'delivery_lane_type', 'date_type']
  MANIFEST_DATE           = 'manifest_date'
  FIRST_DISPATCH_DATE     = 'first_dispatch_date'
  DATE_TYPE_OPTIONS       = [MANIFEST_DATE, FIRST_DISPATCH_DATE]


  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns


  def self.default_form
    TripSchedulePerformanceReportEnhancedForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                          :end_date => Time.current.strftime("%B %d, %Y"),
                                          :report_format => HTML_FORMAT,
                                          :pickup_lane_type => 'true',
                                          :line_haul_lane_type => 'true',
                                          :feeder_lane_type => 'true',
                                          :delivery_lane_type => 'true',
                                          :selected_columns => TripSchedulePerformanceReportEnhanced::SELECTED_ATTRIBUTES)
  end

end

