class ConsignmentStatusReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['consignor_company_id', 'consignor_address_id','consignee_company_id', 'consignee_address_id', 
                                                     'consignor_facility_name', 'consignee_facility_name', 'created_consignments', 'current_company_id',
                                                     'dispatched_consignments', 'delivered_consignments', 'service_id',
                                                     'consignor_location_is_user_location', 'consignee_location_is_user_location', 
                                                     'reason_for_delay_code_id', 'report_format', 'date_type', 'delayed_by_eta', 'delayed_status']

  DELAYED_BY_ORIG_ETA     = 'delayed_by_original_eta'
  DELAYED_BY_CURRENT_ETA  = 'delayed_by_actual_eta'

  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DELIVERY_DATE           = 'delivery_date'
  DELIVERY_RECORDED_DATE  = 'delivery_recorded_date'
  DISPATCH_DATE           = 'dispatch_date'
  DATE_TYPE_OPTIONS       = [READY_FOR_PICKUP_DATE, DELIVERY_DATE, DELIVERY_RECORDED_DATE, DISPATCH_DATE]

  attr_accessor           *ATTRIBUTES

#  validates_presence_of   :consignor_company_id, :message => ': Please select consignor from auto-suggest list'
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range 
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns
  validate                :at_least_one_consignment_status_should_be_selected
  validates_inclusion_of  :date_type, :in => DATE_TYPE_OPTIONS, :allow_blank => false


  def self.default_form
    ConsignmentStatusReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                    :end_date => Time.current.strftime("%B %d, %Y"),
                                    :delivered_consignments => 'true',
                                    :report_format => HTML_FORMAT,
                                    :selected_columns => ConsignmentStatusReport::REPORT_ATTRIBUTES,
                                    :sort_1_column => ConsignmentStatusReport::DELIVERY_DATE,
                                    :sort_1_order => 'asc')
  end

  def at_least_one_consignment_status_should_be_selected
    if created_consignments != 'true' && dispatched_consignments != 'true' &&  delivered_consignments != 'true'
      errors.add(:base, "At least one value to be selected for Consignment Status")
    end
  end

end

