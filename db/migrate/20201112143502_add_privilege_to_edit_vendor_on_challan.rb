class AddPrivilegeToEditVendorOnChallan < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Edit Vendor on Challan/Secondary LR' , name: 'edit_vendor_on_challan', privilege_classification: 'Consignments')
  end

  def down
    cp = CompanyPrivilege.where(name: 'edit_vendor_on_challan', privilege_classification: 'Consignments')
    cp.map(&:destroy) if cp.present?
  end
end