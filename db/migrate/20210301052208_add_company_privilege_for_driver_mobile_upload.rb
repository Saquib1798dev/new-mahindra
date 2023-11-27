class AddCompanyPrivilegeForDriverMobileUpload < ActiveRecord::Migration
 	def up
		cp = CompanyPrivilege.find_or_create_by_name_and_description_and_privilege_classification("import_driver_mobile_number", "Can upload Driver Mobile Number", "File Uploads")
	end

	def down
		cp = CompanyPrivilege.find_by_name_and_description_and_privilege_classification("import_driver_mobile_number", "Can upload Driver Mobile Number", "File Uploads")
		cp.destroy if cp.present?
	end
end
