class ServiceOrderReportForm < DefaultForm
  
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['current_company_id', 
    'provided_service_option_id', 'service_category_name', 'report_format',
    'date_type', 'service_id',  'created_so', 
    'inprogress_so', 'completed_so', 'canceled_so', 'facility_id', 
    'customer_id', 'service_provider_id', 'customer_bill_payment_type', 'vendor_bill_payment_type','service_category_id','totalable_columns']

  START_DATE   				      = 'start_date'
  REQUESTED_COMPLETION_DATE = 'requested_completion_date'
  ACTUAL_COMPLETION_DATE    = 'actual_completion_date'
  EFFECTIVE_START_DATE      = 'effective_start_date'
  EFFECTIVE_END_DATE        = 'effective_end_date'
  

  DATE_TYPE_OPTIONS       = [START_DATE, REQUESTED_COMPLETION_DATE, ACTUAL_COMPLETION_DATE, EFFECTIVE_START_DATE, EFFECTIVE_END_DATE]

  PROVIDED_SERVICE_OPTION = 'provided_service_option_id'

  attr_accessor         *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_so_status_should_be_selected
  validate                :date_type_option_is_blank_must_be_selected
  validate                :service_is_blank_must_be_selected

  def self.default_form
    ServiceOrderReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                            	:end_date => Time.current.strftime("%B %d, %Y"),
                            	:date_type =>  ServiceOrderReportForm::START_DATE,
                              :completed_so => 'true',
                            	:selected_columns  => ServiceOrderReport::SELECTED_ATTRIBUTES,
                              :report_format => HTML_FORMAT
                              )
  end
   def at_least_one_so_status_should_be_selected
    if created_so != 'true' and inprogress_so != 'true' and  completed_so != 'true' and canceled_so != 'true' 
      errors.add(:base, "At least one value to be selected for Service Order Status")
    end
  end
  def date_type_option_is_blank_must_be_selected
    if date_type.blank? 
      errors.add(:base, "Please select date type ")
    end
  end
  def service_is_blank_must_be_selected
  	if provided_service_option_id.blank?
  		errors.add(:base, "Please select a Service")
  	end
  end

end
