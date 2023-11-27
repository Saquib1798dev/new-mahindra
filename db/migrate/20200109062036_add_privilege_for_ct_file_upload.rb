class AddPrivilegeForCtFileUpload < ActiveRecord::Migration

  def up
  	CompanyPrivilege.create(name: "import_create_package_labels", description: "Can upload create package labels", privilege_classification: "File Uploads")
  end

  def down
  	CompanyPrivilege.find_by_name("import_create_package_labels").destroy
  end
end
