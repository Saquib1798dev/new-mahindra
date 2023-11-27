class PrivilegeToRecordAdditionalCharge < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'can_add_additional_vendor_charge', privilege_classification: 'Freight Billing')
    CompanyPrivilege.create(description: 'Can Add Additional Vendor Charge', name: 'can_add_additional_vendor_charge', privilege_classification: 'Freight Billing') unless cp.present?
  end

  def down
    CompanyPrivilege.where(name: 'can_add_additional_vendor_charge', privilege_classification: 'Tasks').map(&:destroy)
  end
end
