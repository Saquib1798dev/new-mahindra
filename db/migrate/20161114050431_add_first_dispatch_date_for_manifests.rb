class AddFirstDispatchDateForManifests < ActiveRecord::Migration
  def up
  	add_column :manifests, :first_dispatch_date, :datetime
  	execute("update manifests set first_dispatch_date = ( select occurred_at from events where manifests.id = events.eventable_id and event_type = 'DISPATCHED' and eventable_type = 'Manifest' limit 1) where first_dispatch_date is null or first_dispatch_date = '0000-00-00 00:00:00'")
  end

  def down
  	remove_column :manifests, :first_dispatch_date
  end
end
