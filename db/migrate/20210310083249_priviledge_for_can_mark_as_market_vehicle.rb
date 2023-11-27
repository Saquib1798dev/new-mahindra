class PriviledgeForCanMarkAsMarketVehicle < ActiveRecord::Migration
  def up
  	CompanyPrivilege.create(description: 'Can Mark As Market Vehicle' , name: 'can_mark_as_market_vehicle', privilege_classification: 'Freight Billing')
  end

  def down
  	CompanyPrivilege.where(name: 'can_mark_as_market_vehicle', privilege_classification: 'Freight Billing').map(&:destroy)
  end
end
