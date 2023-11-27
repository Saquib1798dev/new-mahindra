class IndentStatusReportForm < DefaultForm
  # attr_accessible :title, :body
 ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['shipper_id', 'pickup_branch_id','summary','report_format','report_delivery', 'date_difference']
  attr_accessor           *ATTRIBUTES
    validates_presence_of   :start_date, :end_date, :message => ': Please enter date', :if => Proc.new { |f| f.date_range_type.blank? || f.date_range_type == 'date_range'}

 def self.default_form
    IndentStatusReportForm.new(:start_date => 7.days.ago.strftime("%B %d, %Y"),
                                        :end_date => (Date.today() + 7).strftime("%B %d, %Y") ,
                                        :date_range_type => 'date_range',
                                        :report_format => HTML_FORMAT,
                                       )
  end
end
