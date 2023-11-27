class AddCompanyPrivilegeForEditingEta < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "edit_eta", description: "Can edit eta for consignments", privilege_classification: "Consignments")
  end

  def down
  end
end
