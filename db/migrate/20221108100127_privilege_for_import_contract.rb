class PrivilegeForImportContract < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.create!(name: "import_contract", description: "Can import contract", privilege_classification: "File Uploads")
  end

  def down
    CompanyPrivilege.find_by_name("import_contract").try(&:destroy)
  end
end
