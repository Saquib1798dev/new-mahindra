class AddServiceTaxExemptToProvidedServices < ActiveRecord::Migration
  def up
    add_column :provided_services, :service_tax_exempt, :boolean , :default=>false
  end
  def down
    remove_column :provided_services, :service_tax_exempt
  end
end
