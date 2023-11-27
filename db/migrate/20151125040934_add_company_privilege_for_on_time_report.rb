class AddCompanyPrivilegeForOnTimeReport < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(name: "on_time_delivery_report", description: "Can execute on time delivery report")
  end

  def down
  end
end
