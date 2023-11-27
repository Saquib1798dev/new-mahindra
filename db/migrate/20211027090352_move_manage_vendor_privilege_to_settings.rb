class MoveManageVendorPrivilegeToSettings < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: 'manage_vendors',description: 'Can manage vendors',privilege_classification: 'Consignments').last
    cp.update_attributes(privilege_classification: 'Settings') if cp.present?
  end

  def down
  end
end
