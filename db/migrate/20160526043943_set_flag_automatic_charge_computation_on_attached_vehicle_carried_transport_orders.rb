class SetFlagAutomaticChargeComputationOnAttachedVehicleCarriedTransportOrders < ActiveRecord::Migration
  def up
    TransportOrder.where("attached_vehicle_order_id IS NOT NULL").each { |tr_o|
      tr_o.automatic_charge_computation_not_required!
    }
  end

  def down
  end
end
