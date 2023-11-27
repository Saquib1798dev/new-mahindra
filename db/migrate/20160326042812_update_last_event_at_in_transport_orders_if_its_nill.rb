class UpdateLastEventAtInTransportOrdersIfItsNill < ActiveRecord::Migration
  def up
  	execute("update transport_orders set last_event_at = ( select max(updated_at) from events where transport_orders.id = events.eventable_id ) where last_event_at is null or last_event_at = '0000-00-00 00:00:00'")
  end

  def down
  end
end
