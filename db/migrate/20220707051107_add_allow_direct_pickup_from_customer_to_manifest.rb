class AddAllowDirectPickupFromCustomerToManifest < ActiveRecord::Migration
  def up
    add_column "manifests", "direct_pickup_from_customer", :boolean unless column_exists?(:manifests, :direct_pickup_from_customer)
    cp = CompanyPrivilege.where(:name => "manage_direct_pickup", :description => "Can Manage Direct Pickup", privilege_classification: "Manifests")
    CompanyPrivilege.create(:name => "manage_direct_pickup", :description => "Can Manage Direct Pickup", privilege_classification: "Manifests") unless cp.present?
  end

  def down
    remove_column "manifests", "direct_pickup_from_customer" if column_exists?(:manifests, :direct_pickup_from_customer)
    CompanyPrivilege.where(:name => "manage_direct_pickup", :description => "Can Manage Direct Pickup", privilege_classification: "Manifests").delete_all
  end
end
