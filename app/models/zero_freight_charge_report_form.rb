class ZeroFreightChargeReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['customer_id', 'vendor_id', 'service_id', 'report_format']


  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :one_of_the_customer_or_vendor_is_mandatory
  validate                :sort_fields_should_be_in_selected_columns


  def self.default_form
    ZeroFreightChargeReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                    :end_date => Time.current.strftime("%B %d, %Y"),
                                  	:report_format => HTML_FORMAT,
                                  	:selected_columns => ZeroFreightChargeReport::SELECTED_ATTRIBUTES,
                                  	:sort_1_column => ZeroFreightChargeReport::CONSIGNMENT_NUMBER,
                                  	:sort_1_order => 'asc')
  end

  def one_of_the_customer_or_vendor_is_mandatory
    if customer_id.blank? && vendor_id.blank?
      errors.add(:base, "Please select (Customer or Vendor)")
    end
  end

end

