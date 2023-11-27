class FreightContractReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['contract_name', 'customer_id', 'vendor_id', 'provided_service_option_id',
                                                     'number_of_days', 'date_type', 'report_format', 'current_company_id', 'only_current_rating_rule',
                                                     'expired', 'revision_required', 'created_status', 'closed_status', 'suspended_status']
  
  EFFECTIVE_DATE        = 'effective_date'
  END_DATE              = 'end_date'                                                   
  DATE_TYPE_OPTIONS     = [EFFECTIVE_DATE, END_DATE]

  attr_accessor           *ATTRIBUTES
  
  validate                :at_least_one_column_should_be_selected
  validate                :one_of_the_customer_or_vendor_is_mandatory
  validate                :one_of_the_status_is_mandatory
  validate                :one_of_the_date_range_is_mandatory
  validate                :sort_fields_should_be_in_selected_columns
  validate                :is_selected_vendor
  validate                :is_selected_customer

  def self.default_form
    FreightContractReportForm.new(:date_type => EFFECTIVE_DATE,
                                  :number_of_days => 0,
                                  :created_status => 'true',
                                  :report_format => HTML_FORMAT,
                                  :selected_columns => FreightContractReport::SELECTED_ATTRIBUTES,
                                  :sort_1_column => FreightContractReport::CONTRACT_NAME,
                                  :sort_1_order => 'asc')
  end

  def one_of_the_customer_or_vendor_is_mandatory
    if customer_id.blank? && vendor_id.blank?
      errors.add(:base, "Please select Customer or Vendor ")
    end
  end

  def one_of_the_status_is_mandatory
    if created_status.blank? && suspended_status.blank? && closed_status.blank?
      errors.add(:base, "At least one value to be selected for Contract Status")
    end
  end

  def one_of_the_date_range_is_mandatory
    if revision_required.blank? && expired.blank? && number_of_days.blank?
      errors.add(:base, "Number of Days is mandiatory")
    end
  end

  def is_selected_vendor
    if (@vendor_id.present? && @vendor_id == current_company_id && @customer_id.blank?) && 
          (selected_columns & FreightContractReport::RATING_RULE_ATTRIBUTES).present?
        errors.add(:base, "Please select customer to get detail level report") 
    end
  end

  def is_selected_customer
    if (@customer_id.present? && @customer_id == current_company_id && @vendor_id.blank?) &&
         (selected_columns & FreightContractReport::RATING_RULE_ATTRIBUTES).present?
        errors.add(:base, "Please select Vendor to get detail level report")
    end
  end
end

