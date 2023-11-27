class AddScanAndDeliverLrUserPrivilegeToAndroidAppViews < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_scan_and_deliver_lr_from_android_app",description: "Can Scan And Deliver Consignment", privilege_classification: "App Views") unless CompanyPrivilege.find_by_name("can_scan_and_deliver_lr_from_android_app").present?
    
  end

  def down
    CompanyPrivilege.find_all_by_name(["can_scan_and_deliver_lr_from_android_app"] ).map(&:destroy)
  end
end
