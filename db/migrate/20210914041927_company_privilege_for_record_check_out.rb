class CompanyPrivilegeForRecordCheckOut < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "can_record_gate_check_out", description: "Can Record Gate Check Out", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.where(name: "can_record_gate_check_out", description: "Can Record Gate Check Out", privilege_classification: "Mobile - Browser").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_record_gate_check_out", description: "Can Record Gate Check Out", privilege_classification: "Mobile - Browser")
    cp.map(&:destroy) if cp.present?
  end
end
