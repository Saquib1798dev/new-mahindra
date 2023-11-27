class CreateFuelLocations < ActiveRecord::Migration
  def up
  	unless table_exists?(:fuel_locations)
	    create_table :fuel_locations do |t|
	      t.string     :name
          t.text       :description
          t.integer    :company_id
          t.userstamps
	      t.timestamps
	    end
	end
  CompanyPrivilege.create(name: "can_manage_fuel_locations", description: "Can Manage Fuel Location", privilege_classification: "Freight Billing")
  end

  def down
  	drop_table :fuel_locations if table_exists?(:fuel_locations)
    CompanyPrivilege.where(name: "can_manage_fuel_locations", description: "Can Manage Fuel Location", privilege_classification: "Freight Billing").map(&:destroy)
  end
end
