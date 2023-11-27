class AddAdditionalRefInFuelCharge < ActiveRecord::Migration
  def up
  	add_column :fuel_charges, :service_provider_id, :integer
  	add_column :fuel_charges, :location_ref1, :string
  	add_column :fuel_charges, :location_ref2, :string
  	add_column :fuel_charges, :location_ref3, :string

  	nmr = NotificationMasterRecord.where(name: 'Contract.RevisionRequired').first
    nmr = NotificationMasterRecord.create!(name: 'Contract.RevisionRequired', sequence_number: 30, category: 'Contract') if nmr.blank?
    emr = EventMasterRecord.where(name: 'REVISION_REQUIRED', entity_type: 'Contract').first
    EventMasterRecord.create!(name: 'REVISION_REQUIRED', entity_type: 'Contract', sequence_number: 15, is_selectable_from_ui: false, notification_master_record_id: nmr.try(:id)) if emr.blank?
  end

  def down
  	remove_column :fuel_charges, :service_provider_id
  	remove_column :fuel_charges, :location_ref1
  	remove_column :fuel_charges, :location_ref2
  	remove_column :fuel_charges, :location_ref3

  	EventMasterRecord.where(name: 'REVISION_REQUIRED', entity_type: 'Contract').delete_all
    NotificationMasterRecord.where(name: 'Contract.RevisionRequired').delete_all
  end
end
