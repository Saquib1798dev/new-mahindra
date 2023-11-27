class InventoryAuditReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'owner_id', 'manufacturer_id', 'product_id', 'facility_id', 'location', 'product_name',
                          'report_format', 'consignment_number', 'operation', 'current_user_id', 'reason_code']

  attr_accessor           *ATTRIBUTES
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
#  validates_presence_of   :owner_id  
#  validates_presence_of   :facility_id
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected


  def self.default_form
    InventoryAuditReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                            :end_date => Time.current.strftime("%B %d, %Y"),
                            :report_format => HTML_FORMAT,
                            :selected_columns => InventoryAuditReport::REPORT_ATTRIBUTES,
                            :sort_1_column => InventoryAuditReport::OPERATION_DATE,
                            :sort_1_order => 'desc')
  end

end
