class AddCompanyPrivilegeForManageSupplementaryServices < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "manage_supplementary_services",description: "Can manage Supplementary Services", privilege_classification: "Settings")
  end

  def down
  	CompanyPrivilege.find_by_name("manage_supplementary_services").try(:destroy)
  end
end
