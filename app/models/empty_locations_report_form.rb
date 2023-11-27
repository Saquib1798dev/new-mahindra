class EmptyLocationsReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'facility_id', 'size_code', 'size_code_description', 'capacity', 'max_weight', 'number_of_locations', 'total_capacity',
                          'report_format', 'current_user_id']

  attr_accessor           *ATTRIBUTES
  validates_presence_of   :facility_id


  def self.default_form
    EmptyLocationsReportForm.new( :report_format => HTML_FORMAT,
                            :selected_columns => EmptyLocationsReport::REPORT_ATTRIBUTES,
                            :sort_1_column => EmptyLocationsReport::CAPACITY,
                            :sort_1_order => 'desc')
  end
end
