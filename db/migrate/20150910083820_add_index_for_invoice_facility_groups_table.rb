class AddIndexForInvoiceFacilityGroupsTable < ActiveRecord::Migration
  def up
    add_index "invoice_facility_groups", ["company_relationship_id"], name: "idx_invoice_facility_groups_1"
  end

  def down
    remove_index "invoice_facility_groups", name: "idx_invoice_facility_groups_1"
  end
end
