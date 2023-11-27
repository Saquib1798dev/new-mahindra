class ChangeMobile2PrivilegeName < ActiveRecord::Migration
  def change
    record_cp = CompanyPrivilege.find_by_description("Can record POD (M2)")
    record_cp.update_attributes(description: "Can record POD (M)")
    scan_cp = CompanyPrivilege.find_by_description("Can Scan POD (M2)")
    scan_cp.update_attributes(description: "Can Scan POD (M)")
  end
end
