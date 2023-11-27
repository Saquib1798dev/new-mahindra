class AddCOmpanyPriviliegeForForceRecompute < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(:name => "can_force_recompute_charges", :description => "Can Force recompute charges", privilege_classification: "Freight Billing")
  end

  def down
    CompanyPrivilege.find_by_name("can_force_recompute_charges").try(:destroy)
  end
end
