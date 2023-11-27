class FreightInvoiceReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'report_type', 'service_provider_id', 'shipper_id', 'invoice_status', 'invoice_group', 'invoice_number', 'summary_by', 'pcs',
                                                      'date_type','invoice_prepared', 'invoice_in_progress', 'invoice_submitted', 'invoice_closed', 'report_format','customer_ref_number']

  SELL_SIDE           = 'sell_side'
  BUY_SIDE            = 'buy_side'

  SUMMARY             = 'summary'
  DETAILS             = 'details'
  DETAILS_INCLUDE_LRS = 'details_including_consignments'
  WITH_PCS            = 'with_pcs'
  WITHOUT_PCS         = 'without_pcs'
  NONE                = 'none'
  INVOICE_DATE        = 'invoice_date'
  PCS_DATE            = 'physical_copy_submitted_date'

  DATE_TYPE_OPTIONS   = [INVOICE_DATE, PCS_DATE]

  attr_accessor         *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range
  validate                :report_type_is_mandatory
  validate                :at_least_one_column_should_be_selected
  validate                :at_least_one_status_should_be_selected
  validate                :summary_by_validation
  validate                :buy_side_is_mandatory

  def self.default_form
    FreightInvoiceReportForm.new( :start_date => Time.current.strftime("%B %d, %Y"),
                                  :end_date => Time.current.strftime("%B %d, %Y"),
                                  :summary_by => SUMMARY,
                                  :pcs  => NONE,
                                  :invoice_prepared => 'true',
                                  :report_type => SELL_SIDE,
                                  :selected_columns => FreightInvoiceReport::SUMMARY_ATTRIBUTES,
                                  :report_format => HTML_FORMAT
                                 )
  end

  def report_type_is_mandatory
    if report_type.blank?
      errors.add(:base, "Please select one type")
    end
  end

  def at_least_one_status_should_be_selected
    if invoice_prepared != 'true' and invoice_in_progress != 'true' and  invoice_submitted != 'true' and  invoice_closed != 'true'
      errors.add(:base, "At least one value to be selected for Invoice Status")
    end
  end

  def summary_by_validation
    selected_columns.select! { |x| x.strip.length > 0 }
    if summary_by == SUMMARY && (selected_columns - (FreightInvoiceReport::SUMMARY_ATTRIBUTES + FreightInvoiceReport::BUY_SIDE_ATTRIBUTES)).present?
      errors.add(:base, "Selected columns required Details or Details Including Consignments")
    end
  end

  def buy_side_is_mandatory
    selected_columns.select! { |x| x.strip.length > 0 }
    if report_type != BUY_SIDE && (selected_columns & FreightInvoiceReport::BUY_SIDE_ATTRIBUTES).present?
      errors.add(:base, "Selected columns required Buy Side")
    end
  end

end

