class ConsignmentMonitoringReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'current_location', 'shipper_id', 'provided_service_option_id', 'hold_status', 'eta_date', 'date_difference', 'summary_by_service','summary_by_hold_type',
                                                      'current_location_is_user_location', 'delivery_location', 'delivery_location_is_user_location', 'report_format']

  ONLY_ON_HOLD           = 'only_on_hold'
  NOT_ON_HOLD            = 'not_on_hold'
  BOTH             			 = 'both'


  PAST                   = 'past'
  TODAY                  = 'today'
  TOMORROW               = 'tomorrow'
  ETA_DATE_OPTIONS       = [PAST, TODAY, TOMORROW]

  attr_accessor         *ATTRIBUTES

  def self.default_form
    ConsignmentMonitoringReportForm.new(:start_date => Time.current.strftime("%B %d, %Y"),
                                        :end_date => Time.current.strftime("%B %d, %Y"),
                                        :date_range_type => 'date_range',
                                        :hold_status => BOTH,
                                        :summary_by_service => 'false',
                                        :summary_by_hold_type => 'false',
                                        :report_format => HTML_FORMAT,
                                       )
  end


end

