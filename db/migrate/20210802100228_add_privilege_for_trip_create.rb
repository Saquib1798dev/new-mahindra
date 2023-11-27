class AddPrivilegeForTripCreate < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_create_trip', description: 'Can Create Trip', privilege_classification: 'Manifests') unless CompanyPrivilege.where(name: 'can_create_trip', privilege_classification: 'Manifests').present?
  end

  def down
    CompanyPrivilege.where(name: "can_create_trip", privilege_classification: 'Manifests').try(:destroy)
  end
end
