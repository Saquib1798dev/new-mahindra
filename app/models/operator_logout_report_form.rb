class OperatorLogoutReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['group_id', 'operator_id', 'current_company_id', 'report_format']

  attr_accessor         *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range

  def self.default_form
    OperatorLogoutReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                            	:end_date => Time.current.strftime("%B %d, %Y"),
    						    :selected_columns  => OperatorLogoutReport::SELECTED_ATTRIBUTES,
                                :report_format => HTML_FORMAT
                                )
  end

end
