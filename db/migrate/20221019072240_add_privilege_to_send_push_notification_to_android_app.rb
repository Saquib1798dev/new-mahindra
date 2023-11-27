class AddPrivilegeToSendPushNotificationToAndroidApp < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "can_send_push_notifications_to_android_app", description: "Can Send Push Notifications", privilege_classification: "App Views") unless CompanyPrivilege.where(name: "can_send_push_notifications_to_android_app", description: "Can Send Push Notifications", privilege_classification: "App Views").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "can_send_push_notifications_to_android_app", description: "Can Send Push Notifications", privilege_classification: "App Views")
    cp.map(&:destroy) if cp.present?
  end

end
