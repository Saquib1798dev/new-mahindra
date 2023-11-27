class PlReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['report_format','totalable_columns','type','shipper_id','date_range_type']

  attr_accessor           *ATTRIBUTES

  validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}
  validate                :start_date_and_end_date_should_be_in_range 
  validate                :column_validation

  def self.default_form
    PlReportForm.new( :start_date       => Time.current.strftime("%B %d, %Y"),
                      :end_date         => Time.current.strftime("%B %d, %Y"),
                      :date_range_type  => 'this_week',
                      :report_format    => HTML_FORMAT,
                      :selected_columns => PlReport::REPORT_ATTRIBUTES
                    )
  end
  def column_validation
    selected_columns.select! { |x| x.strip.length > 0 }
    unless (selected_columns.select{|column| column == PlReport::TYPE}).present?
      errors.add(:base, "Please select the Type column")
    end
  end
end
