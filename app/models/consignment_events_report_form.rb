class ConsignmentEventsReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['branch', 'branch_is_user_location', 'event_types', 'report_format', 'current_company_id']


  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns
  validate                :one_of_the_facilities_is_mandatory
  validate                :event_type_should_be_selected


  def self.default_form
    ConsignmentEventsReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                    :end_date => Time.current.strftime("%B %d, %Y"),
                                    :report_format => HTML_FORMAT,
                                    :selected_columns => ConsignmentEventsReport::SELECTED_ATTRIBUTES,
                                    :sort_1_column => ConsignmentEventsReport::CONSIGNMENT_NUMBER,
                                    :sort_1_order => 'asc')
  end

  def one_of_the_facilities_is_mandatory
    if( branch.blank? && branch_is_user_location.blank?)
      errors.add(:base, "Please select one of branch or current location")
    end
  end

  def event_type_should_be_selected
    if event_types.blank?
      errors.add(:base, "At least one value to be selected for event type")
    end
  end

end

