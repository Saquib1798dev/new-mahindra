class AddPrivilegeEditDeliveryDelayReasonCode < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "edit_delivery_delay_reason_code", description: "Can edit delivery delay reason code", privilege_classification: "Consignments")
  end

  def down
  	CompanyPrivilege.find_by_name(name: "edit_delivery_delay_reason_code").try(:destroy)
  end
end
