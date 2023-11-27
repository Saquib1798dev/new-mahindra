class CreateInvoiceFacilityGroups < ActiveRecord::Migration
  def change
    create_table :invoice_facility_groups do |t|
      t.integer :company_relationship_id
      t.string :name, default: ""
      t.string :service_provider_facility_list, default: [].to_yaml
      t.string :shipper_facility_list, default: [].to_yaml

      t.timestamps
    end
  end
end
