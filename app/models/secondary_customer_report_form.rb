class SecondaryCustomerReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['primary_customer', 'city', 'state', 'report_format', 'current_company_id',
                                                     'is_ship_from', 'is_ship_to', 'type', 'date_type']

  CREATED_DATE          = 'created_date'
  UPDATED_DATE          = 'updated_date'
  DATE_TYPE_OPTIONS     = ['Select', CREATED_DATE, UPDATED_DATE]
  attr_accessor           *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validate                :primary_customer_is_mandatory


  def self.default_form
    SecondaryCustomerReportForm.new(:report_format => HTML_FORMAT,
                                    :start_date => Time.current.strftime("%B %d, %Y"),
                                    :end_date => Time.current.strftime("%B %d, %Y"),
                                    :date_type => 'Select',
                                    :selected_columns => SecondaryCustomerReport::SELECTED_ATTRIBUTES,)
  end

  def primary_customer_is_mandatory
    if type == 'secondary_customer' && primary_customer.blank?
      errors.add(:base, "Please select Primary Customer")
    end
  end

end

