class ProcEfficiencyReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['service_provider_id', 'report_format', 'shipper_id', 'service_id', 'lr', 'trip_order', 
                                                     'attached_vehicle_order', 'date_type', 'vehicle_order', 'service_order']

  DISPATCH_DATE     = 'dispatch_date'
  DELIVERY_DATE     = 'delivery_date'
  DELIVERY_RECORDED_DATE = 'delivery_recorded_date'
  DATE_TYPE_OPTIONS = [DISPATCH_DATE, DELIVERY_DATE, DELIVERY_RECORDED_DATE]

  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range 
  validate                :at_least_one_transport_order_type_should_be_selected
  validate                :at_least_one_column_should_be_selected

  def self.default_form
    ProcEfficiencyReportForm.new( :start_date       => Time.current.strftime("%B %d, %Y"),
                                  :end_date         => Time.current.strftime("%B %d, %Y"),
                                  :lr               => 'true',
                                  :date_type        => DELIVERY_DATE,
                                  :report_format    => HTML_FORMAT,
                                  :selected_columns => ProcEfficiencyReport::REPORT_ATTRIBUTES,
                                )
  end

  def at_least_one_transport_order_type_should_be_selected
    if lr != 'true' and trip_order != 'true' and  attached_vehicle_order != 'true' and vehicle_order != 'true' and service_order != 'true'
      errors.add(:base, "At least one value to be selected for Type")
    end
  end
end
