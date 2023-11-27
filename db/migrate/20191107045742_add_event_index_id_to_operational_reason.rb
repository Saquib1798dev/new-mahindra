class AddEventIndexIdToOperationalReason < ActiveRecord::Migration
  def up
  	add_index :operational_reasons, :event_id
  	remove_index :operational_reasons, :operationable_type
  end

  def down
  	remove_index :operational_reasons, :event_id
  	add_index :operational_reasons, :operationable_type
  end
end
