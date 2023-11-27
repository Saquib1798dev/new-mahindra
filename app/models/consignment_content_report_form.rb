class ConsignmentContentReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['consignor_company_id', 'consignor_address_id','consignee_company_id',
                                                     'consignee_address_id', 'delivery_status', 'consignor_facility_name',
                                                     'consignee_facility_name','report_format', 'current_company_id',
                                                     'pod_status', 'date_type', 'created_consignments', 'dispatched_consignments',
                                                     'delivered_consignments', 'invoice_status',
                                                     'totalable_columns', 'current_location',
                                                     'current_location_is_user_location', 'shipper_id', 'service_id',
                                                     'reason_for_delay_code_id',
                                                     'delayed_by_eta', 'delayed_status']

  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :sort_fields_should_be_in_selected_columns
  validate                :at_least_one_column_should_be_selected
  validate                :at_least_one_consignment_status_should_be_selected


  def self.default_form
    ConsignmentContentReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                            :end_date => Time.current.strftime("%B %d, %Y"),
                            :date_type => DeliveryReportForm::READY_FOR_PICKUP_DATE,
                            :delivered_consignments => 'true',
                            :report_format => HTML_FORMAT,
                            :selected_columns => ConsignmentContentReport::REPORT_ATTRIBUTES,
                            :sort_1_column => ConsignmentContentReport::CONSIGNMENT_NUMBER,
                            :sort_1_order => 'asc')
  end

  def at_least_one_consignment_status_should_be_selected
    if created_consignments != 'true' and dispatched_consignments != 'true' and  delivered_consignments != 'true'
      errors.add(:base, "At least one value to be selected for Consignment Status")
    end
  end

end


