class CityReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['state', 'report_format', 'current_company_id']


  attr_accessor           *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected


  def self.default_form
    CityReportForm.new(:report_format => HTML_FORMAT, :selected_columns => CityReport::SELECTED_ATTRIBUTES,)
  end

end

