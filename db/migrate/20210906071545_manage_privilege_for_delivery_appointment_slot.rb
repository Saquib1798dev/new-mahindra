class ManagePrivilegeForDeliveryAppointmentSlot < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "can_manage_delivery_appointment_slot",description: "Can Manage Delivery Appointment Slot", privilege_classification: "Consignments") unless CompanyPrivilege.find_by_name("can_manage_delivery_appointment_slot").present?
  end

  def down
    CompanyPrivilege.find_all_by_name(["can_manage_delivery_appointment_slot"] ).map(&:destroy)
  end
end
