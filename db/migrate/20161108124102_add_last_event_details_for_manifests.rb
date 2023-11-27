class AddLastEventDetailsForManifests < ActiveRecord::Migration
  def up
  	add_column :manifests, :last_event_at, :datetime
  	add_column :manifests, :last_event_type, :string
  	add_column :manifests, :last_event_description, :string
    execute("update manifests set last_event_at = ( select max(updated_at) from events where manifests.id = events.eventable_id ) where last_event_at is null or last_event_at = '0000-00-00 00:00:00'")
  end

  def down
  	remove_column :manifests, :last_event_at
  	remove_column :manifests, :last_event_type
  	remove_column :manifests, :last_event_description
  end
end
