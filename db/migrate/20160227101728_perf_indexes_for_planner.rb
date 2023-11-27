class PerfIndexesForPlanner < ActiveRecord::Migration
  def up
    add_index(:transport_orders, [:type, :service_provider_id, :current_location_facility_id], name: :perf_transport_orders_current_location_idx)
  end

  def down
    remove_index(:transport_orders, name: :perf_transport_orders_current_location_idx)
  end
end
