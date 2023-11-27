class AddCompanyPriviliageForRecordPodHandheld < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "record_pod_on_handheld", description: "Can Record POD on handheld", privilege_classification: "Mobile - Browser")
  	CompanyPrivilege.create(name: "scan_pod_on_handheld", description: "Can Scan POD on handheld", privilege_classification: "Mobile - Browser")
  end

  def down
  	CompanyPrivilege.find_by_name('record_pod_on_handheld').try(:destroy)
  	CompanyPrivilege.find_by_name('scan_pod_on_handheld').try(:destroy)
  end
end
