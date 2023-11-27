class AddComapnyPrivilegeForDeliveryPerformanceReport < ActiveRecord::Migration
  def up
  	 CompanyPrivilege.create(name: "service_provider_delivery_performance_report", description: "Can execute on service provider delivery performance report")
  	 CompanyPrivilege.create(name: "customer_delivery_performance_report", description: "Can execute on customer delivery performance report")
  end

  def down
  end
end
