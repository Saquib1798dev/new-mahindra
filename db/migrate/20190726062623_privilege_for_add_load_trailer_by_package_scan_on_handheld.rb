class PrivilegeForAddLoadTrailerByPackageScanOnHandheld < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "add_load_trailer_by_package_scan_on_handheld", description: "Can Add & Load Trailer by Package Scan", privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.find_by_name("add_load_trailer_by_package_scan_on_handheld").try(:destroy)
  end
end
