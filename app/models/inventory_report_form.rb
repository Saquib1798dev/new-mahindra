class InventoryReportForm < DefaultForm
  ATTRIBUTES            = DefaultForm::ATTRIBUTES + [ 'owner_id', 'manufacturer_id', 'product_id', 'facility_id', 'location', 'product_name',
                          'report_format', 'current_user_id']

  attr_accessor           *ATTRIBUTES
  validate               :facility_or_owner_mandatory
  validate               :at_least_one_column_should_be_selected


  def self.default_form
    InventoryReportForm.new( :report_format => HTML_FORMAT,
                            :selected_columns => InventoryReport::REPORT_ATTRIBUTES,
                            :sort_1_column => InventoryReport::PRODUCT,
                            :sort_1_order => 'asc')
  end

  private
    def facility_or_owner_mandatory
      errors.add(:base, "Facility or Owner should be specified") unless facility_id.presence || owner_id.presence
    end
end
