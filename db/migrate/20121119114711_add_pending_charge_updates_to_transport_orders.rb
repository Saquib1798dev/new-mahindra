class AddPendingChargeUpdatesToTransportOrders < ActiveRecord::Migration
  def self.up
    add_column :transport_orders, :pending_charge_updates, :boolean

    emr = EventMasterRecord.new(:name => 'READY_FOR_INVOICE',
                                :entity_type => 'Lr', 
                                :sequence_number => 190, 
                                :is_selectable_from_ui => true
                               )
    emr.id = 50
    emr.send(:create_without_callbacks)
  end

  def self.down
    remove_column :transport_orders, :pending_charge_updates
    EventMasterRecord.find_all_by_name_and_entity_type('READY_FOR_INVOICE', 'Lr').map(&:destroy_without_callbacks)
  end
end
