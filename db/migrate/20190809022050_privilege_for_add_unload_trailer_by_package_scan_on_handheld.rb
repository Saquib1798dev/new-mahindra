class PrivilegeForAddUnloadTrailerByPackageScanOnHandheld < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "add_unload_trailer_by_package_scan_on_handheld", description: "Can Add & Unload Trailer by Package Scan", privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.find_by_name("add_unload_trailer_by_package_scan_on_handheld").try(:destroy)
  end
end
