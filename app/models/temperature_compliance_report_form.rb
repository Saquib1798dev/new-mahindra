class TemperatureComplianceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['shipper_id', 'summary_view_type', 'summary_complain_type', 'report_format']

  SUMMARY           = 'summary'
  DETAILS 	        = 'details'
  COMPLAINED        = 'compliance' 
  NOT_COMPLAINED    = 'not_compliance'
  BOTH              = 'both'

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range


  def self.default_form
    TemperatureComplianceReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                         :end_date => Time.current.strftime("%B %d, %Y"),
                                         :summary_view_type => SUMMARY,
                                         :selected_columns  => TemperatureComplianceReport::ALL_ATTRIBUTES,
                                         :summary_complain_type => BOTH,
                                         :report_format => HTML_FORMAT,
                                        )
  end

end

