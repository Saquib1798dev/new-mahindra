class SecondaryLrOrChallanReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['vendor_company_id', 'customer_company_id', 'customer_address_id', 'customer_facility_name','report_format', 
                                                     'current_company_id', 'is_pickup_lane', 'is_line_haul_lane', 'is_delivery_lane', 'origin', 'attached_vehicles',
                                                     'origin_is_user_location', 'vehicle_type', 'vehicle_no', 'procured_for', 'provided_service_option_id', 'chargeable',
                                                     'created', 'delivered', 'dispatched', 'manifest_route', 'reason_for_delay_code_id', 'delayed_by_eta', 'delayed_status', 'emails',
                                                     'totalable_columns','origin_city','destination_city','payment_recording','shipper_id']

  DELAYED_BY_ORIG_ETA     = 'delayed_by_original_eta'
  DELAYED_BY_CURRENT_ETA  = 'delayed_by_actual_eta'

  ATTACHED_VEHICLES_INCLUDE   = 'include'
  ATTACHED_VEHICLES_EXCLUDE   = 'exclude'
  ATTACHED_VEHICLES_ONLY      = 'only'

  PAYMENT_RECORDING_COMPLETED   = 'completed'
  PAYMENT_RECORDING_INCOMPLETE  = 'incomplete'
  PAYMENT_RECORDING_ALL         = 'all'
  PAYMENT_RECORDING_NONE        = 'none'
  
  attr_accessor           *ATTRIBUTES
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns
  validate                :at_least_one_status_should_be_selected

  def self.default_form
    SecondaryLrOrChallanReportForm.new(:start_date        => Time.current.strftime("%B %d, %Y"),
                                       :end_date          => Time.current.strftime("%B %d, %Y"),
                                       :report_format     => HTML_FORMAT,
                                       :attached_vehicles => ATTACHED_VEHICLES_INCLUDE,
                                       :payment_recording    => PAYMENT_RECORDING_ALL,
                                       :delivered         => 'true',
                                       :selected_columns  => SecondaryLrOrChallanReport::SELECTED_ATTRIBUTES,
                                       :sort_1_column     => SecondaryLrOrChallanReport::VENDOR_NAME,
                                       :sort_1_order      => 'asc'
                                      )
  end

  def at_least_one_status_should_be_selected
    if created != 'true' and dispatched != 'true' and  delivered != 'true'
      errors.add(:base, "At least one value to be selected for Status")
    end
  end

end

