class AddCompanyPrivilegeForMobile2RecordEventLrMnifest < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "record_event_lr_on_mobile", description: "Can Record Event for Lr (M)", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.find_by_name("record_event_lr_on_mobile").present?
    CompanyPrivilege.create(name: "record_event_manifest_on_mobile", description: "Can Record Event for Manifest (M)", privilege_classification: "Mobile - Browser") unless CompanyPrivilege.find_by_name("record_event_manifest_on_mobile").present?
  end

  def down
    CompanyPrivilege.find_by_name("record_event_lr_on_mobile").try(:destroy)
    CompanyPrivilege.find_by_name("record_event_manifest_on_mobile").try(:destroy)
  end
end
