class ManageTripHandHeld < ActiveRecord::Migration
  def up
  	add_column :manifests, :reference_number, :string
  	CompanyPrivilege.create(name: "create_trip_on_handheld", description: "Can Create Trip on handheld", privilege_classification: "Mobile - Browser")
  end

  def down
  	remove_column :manifests, :reference_number
  	CompanyPrivilege.find_by_name('create_trip_on_handheld').try(:destroy)
  end
end
