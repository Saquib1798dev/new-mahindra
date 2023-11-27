class DeliveryReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['consignor_company_id', 'consignor_address_id','consignee_company_id',
                                                     'consignee_address_id', 'delivery_status', 'consignor_facility_name',
                                                     'consignee_facility_name','report_format', 'current_company_id',
                                                     'pod_status', 'date_type', 'created_consignments', 'dispatched_consignments',
                                                     'delivered_consignments', 'invoice_status',
                                                     'totalable_columns', 'pickup_branch', 'delivery_branch', 'current_location',
                                                     'pickup_branch_is_user_location', 'delivery_branch_is_user_location',
                                                     'current_location_is_user_location', 'shipper_ids', 'service_id',
                                                     'provided_service_option_id', 'reason_for_delay_code_id',
                                                     'ref1', 'ref2', 'delayed_by_eta', 'delayed_status','payment_mode',
                                                     'lost_consignments', 'unclaimed_consignments', 'request_rto', 'rto', 'canceled',
                                                     'split','reached_destination_at','attempted','number_of_attempt', 'cod_consignments',
                                                     'cod_payment_mode', 'consignment_type']

  ALL_DELIVERED         = 'all_delivered'
  ONLY_EXCEPTIONS       = 'only_exceptions'

  WITH_POD              = 'with_pod'
  WITHOUT_POD           = 'without_pod'
  BOTH                  = 'both'

  PICKUP                = 'pickup'
  DELIVERY              = 'delivery'
  NONE                  = 'none'

  INVOICED              = 'invoiced'
  UNINVOICED            = 'uninvoiced'

  DELAYED_BY_ORIG_ETA     = 'delayed_by_original_eta'
  DELAYED_BY_CURRENT_ETA  = 'delayed_by_actual_eta'

  READY_FOR_PICKUP_DATE   = 'ready_for_pickup_date'
  DELIVERY_DATE           = 'delivery_date'
  DELIVERY_RECORDED_DATE  = 'delivery_recorded_date'
  DISPATCH_DATE           = 'dispatch_date'
  CREATED_DATE            = 'created_date'
  DATE_TYPE_OPTIONS       = [READY_FOR_PICKUP_DATE, DELIVERY_DATE, DELIVERY_RECORDED_DATE, DISPATCH_DATE,CREATED_DATE]

  attr_accessor           *ATTRIBUTES

#  validates_presence_of   :consignor_company_id, :message => ': Please select consignor from auto-suggest list'
  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :date_type_option_is_blank_must_be_select_current_location
  validate                :at_least_one_column_should_be_selected
  validate                :sort_fields_should_be_in_selected_columns
  validate                :at_least_one_consignment_status_should_be_selected
  # validate                :one_of_the_facilities_is_mandatory


  def self.default_form
    DeliveryReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                            :end_date => Time.current.strftime("%B %d, %Y"),
                            :date_type =>  DeliveryReportForm::READY_FOR_PICKUP_DATE,
                            :delivery_status => ALL_DELIVERED,
                            :invoice_status => BOTH,
                            :pod_status => BOTH,
                            :attempted => NONE,
                            :number_of_attempt => 1,
                            :delivered_consignments => 'true',
                            :report_format => HTML_FORMAT,
                            :selected_columns => DeliveryReport::REPORT_ATTRIBUTES,
                            :sort_1_column => DeliveryReport::CONSIGNMENT_NUMBER,
                            :sort_1_order => 'asc')
  end

  def at_least_one_consignment_status_should_be_selected
    if created_consignments != 'true' and dispatched_consignments != 'true' and  delivered_consignments != 'true' and 
       lost_consignments != 'true' and unclaimed_consignments != 'true' and request_rto != 'true' and rto != 'true' and 
       canceled != 'true' and split != 'true'
      errors.add(:base, "At least one value to be selected for Consignment Status")
    end
  end

  def date_type_option_is_blank_must_be_select_current_location
    if date_type.blank? && current_location_is_user_location.blank? && current_location.blank?
      errors.add(:base, "Change date type or select current location")
    end
  end

  def one_of_the_facilities_is_mandatory
    if((consignee_facility_name.blank? || consignee_company_id.blank?) &&
       (consignor_facility_name.blank? || consignor_company_id.blank?) &&
       shipper_ids.blank? &&
       pickup_branch.blank? && delivery_branch.blank? && current_location.blank? &&
       pickup_branch_is_user_location.blank? &&
       delivery_branch_is_user_location.blank? &&
       current_location_is_user_location.blank?)
      errors.add(:base, "Please select one of shipper, consignee, consignor, pickup, delivery or current location")
    end
  end

end

