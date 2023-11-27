class CreateAttachedVehicleReplacement < ActiveRecord::Migration
  def up
  	create_table :attached_vehicle_replacements do |t|
  		t.integer :attached_vehicle_id
  		t.integer :vehicle_id
  		t.integer :driver_id
      t.string  :status, limit: 50
  		t.string  :type,   limit: 50
  		t.datetime :start_date
  		t.datetime :end_date
      t.boolean :is_temporary, default: true
      t.userstamps
  		t.timestamps
  	end
    EventMasterRecord.create(name: "GENERAL", entity_type: 'AttachedVehicle', is_selectable_from_ui: true)
  end

  def down
  	drop_table :attached_vehicle_replacements
    EventMasterRecord.where(name: "GENERAL", entity_type: 'AttachedVehicle').map(&:destroy)
  end
end
