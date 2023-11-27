class AddCompanyPrivilegeForDeliveryDelayAnalysisReport < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(name: "delivery_delay_analysis_report", description: "Can execute Delivery Delay Analysis report", privilege_classification: "Reports")
  end

  def down
  	CompanyPrivilege.find_by_name('delivery_delay_analysis_report').try(:destroy)
  end
end
