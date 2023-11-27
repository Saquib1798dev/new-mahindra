class AddColumnAdditionalNotesDepsIncidents < ActiveRecord::Migration
  def up
  	add_column(:deps_incidents, :additional_notes, :text) unless column_exists?(:deps_incidents, :additional_notes)
  end

  def down
  	remove_column(:deps_incidents, :additional_notes) if column_exists?(:deps_incidents, :additional_notes)
  end
end
