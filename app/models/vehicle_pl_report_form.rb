class VehiclePlReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['report_format','display_type','totalable_columns','vehicle_number','type', 'date_range_type']

  ATTACHED_VEHICLE = 'attached_vehicle'
  MARKET_VEHICLE = 'market_vehicle'
  BOTH = 'both'
  DETAIL = 'detail'
  SUMMARY = 'summary'

  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range 
  validate                :column_validation

  def self.default_form
    VehiclePlReportForm.new( :start_date       => Time.current.strftime("%B %d, %Y"),
                              :end_date         => Time.current.strftime("%B %d, %Y"),
                              :type             => BOTH,
                              :date_range_type  => 'this_week',
                              :display_type      => SUMMARY,
                              :report_format    => HTML_FORMAT,
                              :selected_columns => VehiclePlReport::REPORT_ATTRIBUTES
                            )
  end

  def column_validation
    selected_columns.select! { |x| x.strip.length > 0 }
    unless (selected_columns.select{|column| column == VehiclePlReport::VEHICLE}).present?
      errors.add(:base, "Please select the Vehicle column")
    end
  end

end
