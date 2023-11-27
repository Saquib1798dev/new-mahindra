class UpdatePrivilegeForPackageLabelFileUpload < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.find_by_name("import_create_package_labels")
    cp.update_attributes!(description: "Assign Package Labels") if cp.present?
  end

  def down
    CompanyPrivilege.find_by_name("import_create_package_labels").destroy
  end
end
