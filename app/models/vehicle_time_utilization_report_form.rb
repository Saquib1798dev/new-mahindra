class VehicleTimeUtilizationReportForm < DefaultForm
  ATTRIBUTES  = DefaultForm::ATTRIBUTES + ['vehicle_number','service_provider_id', 'report_format','totalable_columns','summary_by','include_day']

  DETAILS         = 'details'
  SUMMARY         = 'summary'

  attr_accessor         *ATTRIBUTES

  validates_presence_of :start_date, :end_date, :message => ":Please enter date", :if => Proc.new{|f| f.date_range_type.blank? || f.date_range_type == 'date_range'}

  validate :start_date_and_end_date_should_be_in_range
  validate :at_least_one_column_should_be_selected
  validate :column_validation

  def self.default_form
    VehicleTimeUtilizationReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                         :end_date => Time.current.strftime("%B %d, %Y"),
                                         :summary_by => SUMMARY,
                                         :selected_columns  => VehicleTimeUtilizationReport::REPORT_ATTRIBUTES,
                                         :report_format => HTML_FORMAT,
                                        )
  end

  def column_validation
    selected_columns.select! { |x| x.strip.length > 0 }
    if (VehicleTimeUtilizationReport::REPORT_ATTRIBUTES - selected_columns).present?
      errors.add(:base, "Please select the Date, Vehicle Number, Ran and Idle hours column")
    end
  end
end

