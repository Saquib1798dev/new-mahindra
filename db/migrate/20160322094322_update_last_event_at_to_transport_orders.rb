class UpdateLastEventAtToTransportOrders < ActiveRecord::Migration
  def up
  	#TransportOrder.update_all(last_event_at: :updated_at)
  end

  def down
  end
end
