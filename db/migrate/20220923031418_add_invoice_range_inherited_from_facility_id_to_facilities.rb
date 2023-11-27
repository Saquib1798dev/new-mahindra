class AddInvoiceRangeInheritedFromFacilityIdToFacilities < ActiveRecord::Migration
  def change
    add_column :facilities, :invoice_range_inherited_from_facility_id, :integer
  end
end
