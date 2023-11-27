class ChangeCompanyPrivilageNameOfImportDriverMobileNumber < ActiveRecord::Migration
  def up
  	cp = CompanyPrivilege.find_by_name_and_description_and_privilege_classification("import_driver_mobile_number", "Can upload Driver Mobile Number", "File Uploads")
  	cp.update_attributes(name: 'part_load_tracking_import', description: "Can Import Part-load Tracking") if cp.present?
  end

  def down
  	cp = CompanyPrivilege.find_by_name_and_description_and_privilege_classification("part_load_tracking_import", "Can Upload Part-load Tracking", "File Uploads")
  	cp.update_attributes(name: "import_driver_mobile_number", description: "Can upload Driver Mobile Number")
  end
end
