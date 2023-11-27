class AddColumnToContract < ActiveRecord::Migration
  def up
  	add_column :contracts, :fuel_effective_date, :datetime
    CompanyPrivilege.create!(:name => 'view_customer_contract', :description => 'Can view Customer Contract', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create!(:name => 'view_vendor_contract', :description => 'Can view Vendor Contract',privilege_classification: 'Freight Billing')
  	CompanyPrivilege.create!(:name => 'view_customer_fuel_revision', :description => 'Can view Customer Fuel Revision', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create!(:name => 'view_vendor_fuel_revision', :description => 'Can view Vendor Fuel Revision',privilege_classification: 'Freight Billing')
    EventMasterRecord.create(name: Event::GENERAL, entity_type: "Contract", sequence_number: 40, is_selectable_from_ui: true)
  end

  def down
  	remove_column :contracts, :fuel_effective_date
    CompanyPrivilege.find_by_name('view_customer_contract').try(:destroy)
    CompanyPrivilege.find_by_name('view_vendor_contract').try(:destroy)
  	CompanyPrivilege.find_by_name('view_customer_fuel_revision').try(:destroy)
    CompanyPrivilege.find_by_name('view_vendor_fuel_revision').try(:destroy)
    EventMasterRecord.where(name: Event::GENERAL, entity_type: "Contract").map(&:destroy)
  end
end
