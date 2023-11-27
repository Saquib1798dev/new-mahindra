class AddPrivelegeForTransloading < ActiveRecord::Migration
  def up
  	 CompanyPrivilege.create(name: "can_create_transloading_trip", description: "Can Create Transloading Trip", privilege_classification: "Manifests") unless CompanyPrivilege.where(name: "can_create_transloading_trip", description: "Can Create Transloading Trip", privilege_classification: "Manifests").present?
  end

  def down
  	cp = CompanyPrivilege.where(name: "can_create_transloading_trip", description: "Can Create Transloading Trip", privilege_classification: "Manifests")
  	cp.map(&:destroy) if cp.present?
  end
end
