class AddPrivilegeToDoRateInquiry < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_inquire_rate", description: "Can Inquire Rate", privilege_classification: "Others") unless CompanyPrivilege.where(name: "can_inquire_rate", description: "Can Inquire Rate", privilege_classification: "Others").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_inquire_rate", description: "Can Inquire Rate", privilege_classification: "Others")
    cp.map(&:destroy) if cp.present?
  end
end
