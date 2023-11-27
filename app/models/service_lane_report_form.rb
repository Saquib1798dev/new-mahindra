class ServiceLaneReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['origin_facility', 'origin_city', 'origin_state', 'destination_facility', 'destination_city', 'destination_state',
                                                     'provided_service_option_id', 'service_provider', 'include_stops', 'report_format', 'current_company_id',
                                                     'origin_region','destination_region','shipper_id','company_group_id','truck_category_id']


  attr_accessor           *ATTRIBUTES

  validate                :at_least_one_column_should_be_selected
  validate                :service_provider_is_mandatory
  validate                :service_option_is_mandatory


  def self.default_form
    ServiceLaneReportForm.new(:report_format => HTML_FORMAT,
                              :selected_columns => ServiceLaneReport::SELECTED_ATTRIBUTES,)
  end

  def service_provider_is_mandatory
    if service_provider.blank?
      errors.add(:base, "Please select Service Provider")
    end
  end

  def service_option_is_mandatory
    if provided_service_option_id.blank?
      errors.add(:base, "Please select Provided Service Option")
    end
  end

end

