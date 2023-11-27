class AddLrAppointmentImportPrivilegeToFileUpload < ActiveRecord::Migration
  def up
     CompanyPrivilege.create(name: "import_lr_delivery_appointment",description: "Can Import Lr Delivery Appointment", privilege_classification: "File Uploads") unless CompanyPrivilege.find_by_name("import_lr_delivery_appointment").present?
  end

  def down
    CompanyPrivilege.find_by_name("import_lr_delivery_appointment").map(&:destroy)
  end
end
