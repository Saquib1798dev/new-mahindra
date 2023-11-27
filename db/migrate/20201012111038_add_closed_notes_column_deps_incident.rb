class AddClosedNotesColumnDepsIncident < ActiveRecord::Migration
  def up
  	add_column(:deps_incidents, :closing_notes, :text) unless column_exists?(:deps_incidents, :closing_notes)
  end

  def down
  	remove_column(:deps_incidents, :closing_notes) if column_exists?(:deps_incidents, :closing_notes)
  end
end
