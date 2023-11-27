class VehicleOrDriverPerformanceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['vehicle_number', 'service_provider_id', 'driver_id', 'driver_name', 'origin_facility_id', 'origin_city', 'origin_state', 'destination_facility_id', 
  																									'destination_city', 'destination_state', 'report_format', 'origin', 'destination', 'current_company_id', 'only_attached_vehicle', 
                                                    'basic_summary_by']
  FACILITY 				= 'facility'
  CITY_OR_STATE 	= 'city_or_state'
  VEHICLE         = 'vehicle' 
  DRIVER          = 'driver'
  BOTH            = 'both'

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range


  def self.default_form
    VehicleOrDriverPerformanceReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                             :end_date => Time.current.strftime("%B %d, %Y"),
                                             :origin => FACILITY,
                                             :destination => FACILITY,
                                             :selected_columns  => VehicleOrDriverPerformanceReport::ALL_ATTRIBUTES,
                                             :basic_summary_by => BOTH,
                                             :report_format => HTML_FORMAT,
                                            )
  end

end

