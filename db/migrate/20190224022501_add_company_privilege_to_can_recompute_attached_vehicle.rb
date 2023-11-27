class AddCompanyPrivilegeToCanRecomputeAttachedVehicle < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_recompute_attached_vehicle', description: 'Can Recompute Attached Vehicle', privilege_classification: 'Vehicles') unless CompanyPrivilege.find_by_name('can_recompute_attached_vehicle').present?
  end

  def down
    CompanyPrivilege.where(name: 'can_recompute_attached_vehicle').map(&:destroy)
  end
end
