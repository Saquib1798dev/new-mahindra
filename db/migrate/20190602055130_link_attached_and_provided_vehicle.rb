class LinkAttachedAndProvidedVehicle < ActiveRecord::Migration
  def up
  	pvs = AttachedVehicle.where(service_provider_id: ShipxCustomer.all.map(&:company_id))
  	pvs.each do |pv|
  		av = pv.try(:leased_vehicles).last
  		pv.update_attributes(attached_vehicle_id: av.id) if av.present?
  	end
  end

  def down
  	AttachedVehicle.update_all(attached_vehicle_id: nil)
  end
end
