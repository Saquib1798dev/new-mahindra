class AddInvoiceFacilityIdToFacilities < ActiveRecord::Migration
  def change
    add_column :facilities, :invoice_facility_id, :integer
  end
end
