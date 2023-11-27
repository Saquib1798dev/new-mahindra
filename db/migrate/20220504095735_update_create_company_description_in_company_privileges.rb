class UpdateCreateCompanyDescriptionInCompanyPrivileges < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(name: "create_company", privilege_classification: "Pick up Request").try(:last)
    cp.update_attribute(:description, "Can create new company from request")
  end

  def down
    cp = CompanyPrivilege.where(name: "create_company", privilege_classification: "Pick up Request").try(:last)
    cp.update_attribute(:description, "Can Create New Company")
  end
end
