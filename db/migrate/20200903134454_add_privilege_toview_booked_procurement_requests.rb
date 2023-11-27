class AddPrivilegeToviewBookedProcurementRequests < ActiveRecord::Migration
   def up
     CompanyPrivilege.create(name: "view_booked_procurement_requests", description: "Can View Booked Procurement Requests", privilege_classification: "Procurement Requests") unless CompanyPrivilege.where(name: "view_booked_procurement_requests", description: "Can View Booked Procurement Requests", privilege_classification: "Procurement Requests").present?
  end

  def down
    cp = CompanyPrivilege.where(name: "view_booked_procurement_requests", description: "Can View Booked Procurement Requests", privilege_classification: "Procurement Requests")
    cp.map(&:destroy) if cp.present?
  end
end
