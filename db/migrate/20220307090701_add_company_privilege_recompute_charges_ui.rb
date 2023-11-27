class AddCompanyPrivilegeRecomputeChargesUi < ActiveRecord::Migration
  def up
    CompanyPrivilege.create(description: 'Can Bulk Recompute Charges', name: 'can_bulk_recompute_charges', privilege_classification: 'Freight Billing') unless CompanyPrivilege.where(name: "can_bulk_recompute_charges").exists?
  end

  def down
    CompanyPrivilege.where(name: "can_bulk_recompute_charges", description: "Can Bulk Recompute Charges", privilege_classification: "Freight Billing").map(&:destroy)
  end
end
