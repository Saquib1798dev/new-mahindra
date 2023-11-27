class AddPrivilegeToAttachPodForAndroidApp < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "attach_pod_with_lr_number_scan",description: "Can Attach POD With LR# Scan", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("attach_pod_with_lr_number_scan").present?
  end

  def down
  	CompanyPrivilege.find_all_by_name(["attach_pod_with_lr_number_scan"] ).map(&:destroy)
  end
end
