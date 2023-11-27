class AddPrivilegeToManageDirectDelivery < ActiveRecord::Migration
  def up
    cp = CompanyPrivilege.where(:name => "manage_direct_delivery", :description => "Can Manage Direct Delivery", privilege_classification: "Manifests")
    CompanyPrivilege.create(:name => "manage_direct_delivery", :description => "Can Manage Direct Delivery", privilege_classification: "Manifests") unless cp.present?
  end

  def down
    CompanyPrivilege.where(:name => "manage_direct_delivery", :description => "Can Manage Direct Delivery", privilege_classification: "Manifests").delete_all
  end
end
