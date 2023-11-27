class FacilityPairDistanceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['origin_facility_id', 'origin_company_id', 'destination_facility_id', 'destination_company_id', 
                   	                             'report_format', 'origin', 'destination']
  FACILITY 	      = 'facility'
  COMPANY 	      = 'company'

  attr_accessor         *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns

  def self.default_form
    FacilityPairDistanceReportForm.new(:origin => FACILITY,
                                       :destination => FACILITY,
                                       :selected_columns  => FacilityPairDistanceReport::SELECTED_ATTRIBUTES,
                                       :report_format => HTML_FORMAT,
                                    )
  end

end
