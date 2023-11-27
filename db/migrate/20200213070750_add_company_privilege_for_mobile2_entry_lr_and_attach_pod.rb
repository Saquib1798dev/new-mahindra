class AddCompanyPrivilegeForMobile2EntryLrAndAttachPod < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "scan_pod_by_lr_entry_for_mobile2", description: "Can Scan POD by LR entry (M)", privilege_classification: "Mobile - Browser")
  end

  def down
    CompanyPrivilege.find_by_name("scan_pod_by_lr_entry_for_mobile2").try(:destroy)
  end
end
