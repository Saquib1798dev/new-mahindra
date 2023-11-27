class UpdateIsClosedFlagInTransportOrders < ActiveRecord::Migration
  def up
  	TransportOrder.where(state: TransportOrder::CLOSED_STATUSES).update_all(is_closed: true)
  end

  def down
  end
end
