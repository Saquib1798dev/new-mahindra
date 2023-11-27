class VehicleDistanceUtilizationReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['report_format','vehicle_number', 'target_distance'] 

  THIS_MONTH            = 'this_month'
  LAST_MONTH            = 'last_month'
  DATE_RANGE            = 'date_range'
  DATE_TYPE_OPTIONS     = [THIS_MONTH, LAST_MONTH, DATE_RANGE]

  attr_accessor           *ATTRIBUTES

  def self.default_form
    VehicleDistanceUtilizationReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                            :end_date => Time.current.strftime("%B %d, %Y"),
                            :selected_columns => VehicleDistanceUtilizationReport::ALL_ATTRIBUTES,
                            :report_format => HTML_FORMAT)
  end
end
