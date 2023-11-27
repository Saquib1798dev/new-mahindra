class FreightInvoiceMonitoringReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'report_type', 'service_provider_id', 'shipper_id', 'date_type', 'report_format', 'index', 'selected_company']

  SELL_SIDE         = 'sell_side'
  BUY_SIDE          = 'buy_side'   

  DISPATCH_DATE     = 'dispatch_date'
  DELIVERY_DATE     = 'delivery_date'
  DATE_TYPE_OPTIONS = [DISPATCH_DATE, DELIVERY_DATE]

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :report_type_is_mandatory

  def self.default_form
    FreightInvoiceMonitoringReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                                            :end_date => Time.current.strftime("%B %d, %Y"),
                                            :date_type =>  DISPATCH_DATE,
                                            :report_type => SELL_SIDE,
                                            :report_format => HTML_FORMAT
                                           )
  end

  def report_type_is_mandatory
    if report_type.blank?
      errors.add(:base, "Please select one type")
    end
  end


end

