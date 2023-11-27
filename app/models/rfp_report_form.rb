class RfpReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['rfp_name', 'response_under_review', 'waiting_for_response', 'response_provided', 'response_accepted', 'response_rejected',
                                                     'service_provider_id', 'report_format']


  attr_accessor           *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validate                :rfp_name_mandatory
  validate                :sort_fields_should_be_in_selected_columns


  def self.default_form
    RfpReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                      :end_date => Time.current.strftime("%B %d, %Y"),
                    	:report_format => HTML_FORMAT,
                      :rfp_created => 'true',
                      :selected_columns => RfpReport::SELECTED_ATTRIBUTES,
                      :sort_1_column => RfpReport::SERVICE_PROVIDER,
                    	:sort_1_order => 'asc')
  end

  def rfp_name_mandatory
    if rfp_name.blank?
      errors.add(:base, "Please select RFP name")
    end
  end

end

