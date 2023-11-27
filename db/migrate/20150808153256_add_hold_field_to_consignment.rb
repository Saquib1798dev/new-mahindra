class AddHoldFieldToConsignment < ActiveRecord::Migration
  def up
    add_column :transport_orders, :hold_on_permits, :boolean
    add_column :transport_orders, :hold_on_dacc, :boolean
    add_column :transport_orders, :hold_on_discrepancy, :boolean

    add_column :transport_orders, :hold_remarks_on_permits, :string
    add_column :transport_orders, :hold_remarks_on_dacc, :string
    add_column :transport_orders, :hold_remarks_on_discrepancy, :string
    puts "Migrating TransportOrder: #{TransportOrder.count}, Lr: #{Lr.count}"
    TransportOrder.all.each { |tro|
      tro.hold_on_permits = false
      tro.hold_on_dacc = false
      tro.hold_on_discrepancy = false
      tro.save(validate: false)
    }
  end

  def down
    remove_column :transport_orders, :hold_on_permits
    remove_column :transport_orders, :hold_on_dacc
    remove_column :transport_orders, :hold_on_discrepancy

    remove_column :transport_orders, :hold_remarks_on_permits
    remove_column :transport_orders, :hold_remarks_on_dacc
    remove_column :transport_orders, :hold_remarks_on_discrepancy
  end
end
