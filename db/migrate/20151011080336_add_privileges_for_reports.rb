class AddPrivilegesForReports < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "shipment_and_delivery_detail_report", description: "Can execute shipment and delivery detail report")
    CompanyPrivilege.create(name: "delivery_summary_report", description: "Can execute delivery summary report")
    CompanyPrivilege.create(name: "shipment_summary_report", description: "Can execute shipment summary report")
    CompanyPrivilege.create(name: "vendor_payment_report", description: "Can execute vendor payment report")
    CompanyPrivilege.create(name: "procurement_efficiency_report", description: "Can execute procurement efficiency report'")
    CompanyPrivilege.create(name: "request_status_report", description: "Can execute request status report")
    CompanyPrivilege.create(name: "monthly_target_report", description: "Can execute monthly target report")
    CompanyPrivilege.create(name: "inventory_report", description: "Can execute inventory report")
    CompanyPrivilege.create(name: "inventory_audit_report", description: "Can execute inventory audit report")
    CompanyPrivilege.create(name: "empty_locations_report", description: "Can execute empty locations report")
  end

  def down
  end
end
