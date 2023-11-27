class RevenueReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'shipper_id', 'exclude_submitted_invoice', 'summary_by', 'report_format', 'totalable_columns', 'lr_or_trip_order', 'attached_vehicle_order', 
                                                      'date_type', 'provided_service_option_id']

  SUMMARY    = 'summary'
  DETAILS    = 'details'

  DELIVERY_DATE           = 'delivery_date'
  DISPATCH_DATE           = 'dispatch_date'
  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DATE_TYPE_OPTIONS       = [READY_FOR_PICKUP_DATE, DISPATCH_DATE, DELIVERY_DATE]

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns
  validate                :at_least_one_transport_order_type_should_be_selected

  def self.default_form
    RevenueReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                          :end_date => Time.current.strftime("%B %d, %Y"),
                          :summary_by => SUMMARY,
                          :date_type =>  RevenueReportForm::READY_FOR_PICKUP_DATE,
                          :lr_or_trip_order => 'true',
                          :attached_vehicle_order => 'true',
                          :report_format => HTML_FORMAT,
                          :selected_columns => RevenueReport::SELECTED_ATTRIBUTES
                         )
  end

  def at_least_one_transport_order_type_should_be_selected
    if lr_or_trip_order != 'true' and  attached_vehicle_order != 'true'
      errors.add(:base, "At least one value to be selected for Type")
    end
  end

end

