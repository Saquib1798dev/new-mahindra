class MonthlyTargetReportForm < DefaultForm

  ATTRIBUTES            = DefaultForm::ATTRIBUTES + ['facility_id', 'year', 'month', 'revenue_or_tonnage', 'report_format', 'current_company_id' , 'date_type']
  attr_accessor         *ATTRIBUTES

  TONNAGE                 = 'tonnage'
  REVENUE                 = 'revenue'
  BOTH                    = 'both'
  DELIVERY_DATE           = 'delivery_date'
  DISPATCH_DATE           = 'dispatch_date'
  DATE_TYPE_OPTIONS       = [DISPATCH_DATE, DELIVERY_DATE]

  validates_presence_of       :year, :month
  validates_inclusion_of      :revenue_or_tonnage, :in => [REVENUE, TONNAGE, BOTH], :message => 'Unknown value for Revenue/Tonnage'
  validate                    :valid_month?, :if => Proc.new { |f| f.month }
  validate                    :facility_belongs_to_current_company, :if => Proc.new { |f| f.facility_id.present? && f.current_company_id }



  def self.default_form
    today = Date.current - 1.day
    MonthlyTargetReportForm.new(:year                 => today.year.to_s,
                                :month                => today.month.to_s,
                                :revenue_or_tonnage   => BOTH,
                                :report_format        => HTML_FORMAT,
                                :date_type            => DISPATCH_DATE
                               )
  end 

  protected 

  def facility_belongs_to_current_company
    errors.add(:facility, '^Unknown facility') unless Facility.find_by_id(facility_id).try(:company_id) == current_company_id.to_i
  end

  def valid_month?
    if !(1..12).to_a.include?(month.to_i)
      errors.add(:month, '^Invalid month') 
    elsif Date.new(year.to_i, month.to_i, 1) > Date.current
      errors.add(:month, '^Cannot run report for a future month')
    end
  end

end
