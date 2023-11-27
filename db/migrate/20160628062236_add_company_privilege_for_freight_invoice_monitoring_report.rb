class AddCompanyPrivilegeForFreightInvoiceMonitoringReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "freight_invoice_monitoring_report", description: "Can execute Freight Invoice Monitoring report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('freight_invoice_monitoring_report').try(:destroy)
  end
end
