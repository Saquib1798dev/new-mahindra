class DefaultForm < ActiveForm
  ATTRIBUTES      = ['date_range_type', 'start_date', 'end_date', 'report_delivery', 'send_blank_report',
                     'selected_columns', 'sort_1_column', 'sort_1_order', 'sort_2_column', 'sort_2_order','sort_3_column','sort_3_order']

  def attributes
    hash = {}
    self.class::ATTRIBUTES.each { |k| hash[k] = send k }
    hash
  end

  protected

  def start_date_and_end_date_should_be_in_range
    if date_range_type == 'date_range'
      begin
        valid_start_date = start_date.to_date
        valid_end_date   = end_date.to_date
      rescue => exception
          errors.add(:base, "Invalid date format. Please select date from calendar")
          return
      end
    end

    if end_date.present? && start_date.present? && date_range_type == 'date_range'
      if (end_date.to_date - start_date.to_date).to_i > REPORT_DATE_RANGE
        errors.add(:base, "Start date and End date should not have a difference of more than 31 days")
      end
    end
  end

  def at_least_one_column_should_be_selected
      if selected_columns.join.blank?
        errors.add(:base, "At least one column should be selected for report output")
      end
  end

  def sort_fields_should_be_in_selected_columns
    if selected_columns.present?
      (1..3).each do |i|
        sort_column = send "sort_#{i}_column"
        unless sort_column.blank? || selected_columns.include?(sort_column)
          errors.add(:base, "Sort column #{sort_column.titleize} is not in columns selected for report output") 
        end
      end
    end
  end
end

