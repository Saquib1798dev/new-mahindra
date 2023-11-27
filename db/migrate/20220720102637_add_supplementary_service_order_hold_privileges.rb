class AddSupplementaryServiceOrderHoldPrivileges < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_add_sso_hold",description: "Can Add Supplementary Service Orders Holds", privilege_classification: "Holds") unless CompanyPrivilege.find_by_name("can_add_sso_hold").present?
    CompanyPrivilege.create(name: "can_remove_sso_hold",description: "Can Remove Supplementary Service Orders Holds", privilege_classification: "Holds") unless CompanyPrivilege.find_by_name("can_remove_sso_hold").present?
  end

  def down
    CompanyPrivilege.find_all_by_name(["can_add_sso_hold", "can_remove_sso_hold"] ).map(&:destroy)
  end
end
