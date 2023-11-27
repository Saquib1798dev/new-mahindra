class AddPrivilegeToRecordDockIn < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_record_dock", description: "Can Record Dock", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.where(name: "can_record_dock", description: "Can Record Dock", privilege_classification: "Mobile - Browser").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_record_dock", description: "Can Record Dock", privilege_classification: "Mobile - Browser")
    cp.map(&:destroy) if cp.present?
  end
end
