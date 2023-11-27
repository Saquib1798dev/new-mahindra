class ShipmentSummaryReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['consignor_company_id', 'consignor_address_id',
                          'consignor_facility_name', 'summary_or_detail', 'shipper_id',
                          'report_format', 'current_company_id', 'current_user_id', 'facility_id',
                          'summary_by_branch_or_consignor', 'summary_by_date', 'summary_by_service', 'consignment_status', 'add_pending_pods']

  SUMMARY               = 'summary'
  DETAIL                = 'detail'
  BY_BRANCH             = 'service_branch'
  BY_CONSIGNOR          = 'consignor'

  DISPATCHED            = 'dispatched'
  CREATED               = 'created'
  BOTH                  = 'both'

  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected, :if => Proc.new { |f| f.summary_or_detail == DETAIL}
  validate                :sort_fields_should_be_in_selected_columns, :if => Proc.new { |f| f.summary_or_detail == DETAIL}


  def self.default_form
    ShipmentSummaryReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                                   :end_date => Time.current.strftime("%B %d, %Y"),
                                   :summary_or_detail => SUMMARY,
                                   :report_format => HTML_FORMAT,
                                   :summary_by_branch_or_consignor => BY_CONSIGNOR,
                                   :summary_by_date => 'false',
                                   :summary_by_service => 'false',
                                   :consignment_status => BOTH,
                                   :add_pending_pods => '0',
                                   :selected_columns => ShipmentSummaryReport::DETAILED_ATTRIBUTES - [ShipmentSummaryReport::POD_COPY_RECEIVED],
                                   :sort_1_column => ShipmentSummaryReport::CONSIGNMENT_NUMBER,
                                   :sort_1_order => 'asc')
  end


end

