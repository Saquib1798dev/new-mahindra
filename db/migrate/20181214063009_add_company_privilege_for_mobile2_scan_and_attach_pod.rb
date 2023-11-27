class AddCompanyPrivilegeForMobile2ScanAndAttachPod < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "record_pod_for_mobile2", description: "Can record POD (M2)", privilege_classification: "Mobile - Browser")
    CompanyPrivilege.create(name: "scan_pod_for_mobile2", description: "Can Scan POD (M2)", privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.find_by_name("record_pod_for_mobile2").try(:destroy)
    CompanyPrivilege.find_by_name("scan_pod_for_mobile2").try(:destroy)
  end
end
