class EwayBillReportForm < DefaultForm

	ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['shipper_id', 'consignor_address_id', 'consignor_company_id', 'current_company_id', 'consignor_facility_name', 'filter_type',
                                                     'report_format','eway_bill_number','expiry_date', 'current_company_id','invoice_number','not_required','required_verification_pending','required_validation_error','required_verified']
    attr_accessor *ATTRIBUTES

    validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  	validate                :start_date_and_end_date_should_be_in_range
  	validate                :at_least_one_column_should_be_selected
  	validate                :sort_fields_should_be_in_selected_columns

    def self.default_form
    EwayBillReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                          :end_date => Time.current.strftime("%B %d, %Y"),
                          :filter_type => 'ready_for_pickup_at',
                          :report_format => HTML_FORMAT,
                          :eway_bill_number => EwayBillReport::NO,
                          :invoice_number => EwayBillReport::ALL,
                          :selected_columns => EwayBillReport::SELECTED_ATTRIBUTES)
  end
end