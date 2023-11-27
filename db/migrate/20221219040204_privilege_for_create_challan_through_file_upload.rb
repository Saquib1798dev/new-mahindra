class PrivilegeForCreateChallanThroughFileUpload < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.create!(name: "import_create_challan", description: "Can upload Create Challan", privilege_classification: "File Uploads")
  end

  def down
    CompanyPrivilege.find_by_name("import_create_challan").try(&:destroy)
  end
end
