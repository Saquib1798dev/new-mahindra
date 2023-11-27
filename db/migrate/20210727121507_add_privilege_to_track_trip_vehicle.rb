class AddPrivilegeToTrackTripVehicle < ActiveRecord::Migration
  def up
    CompanyPrivilege.create!(name: 'can_track_trip_vehicle', description: 'Can Track Trip Vehicle', privilege_classification: 'Manifests') unless CompanyPrivilege.where(name: 'can_track_trip_vehicle', privilege_classification: 'Manifests').present?
  end

  def down
    CompanyPrivilege.find_by_name("can_track_trip_vehicle").try(:destroy)
  end
end
