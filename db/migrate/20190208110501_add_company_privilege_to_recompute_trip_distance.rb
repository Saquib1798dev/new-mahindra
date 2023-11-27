class AddCompanyPrivilegeToRecomputeTripDistance < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'recompute_trip_distance', description: 'Recompute Trip Distance', privilege_classification: 'Manifests') unless CompanyPrivilege.find_by_name('recompute_trip_distance').present?
  end

  def down
    CompanyPrivilege.where(name: 'recompute_trip_distance').map(&:destroy)
  end
end

