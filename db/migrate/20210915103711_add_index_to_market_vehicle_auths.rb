class AddIndexToMarketVehicleAuths < ActiveRecord::Migration
  def up
    add_index :market_vehicle_auths, [:request_id],  name: "index_market_vehicle_auths_on_request_id" unless index_exists? :market_vehicle_auths, [:request_id], name: "index_market_vehicle_auths_on_request_id"
    add_index :market_vehicle_auths, [:response_id],  name: "index_market_vehicle_auths_on_response_id" unless index_exists? :market_vehicle_auths, [:response_id], name: "index_market_vehicle_auths_on_response_id"
    add_index :market_vehicle_auths, [:transporter_id],  name: "index_market_vehicle_auths_on_transporter_id" unless index_exists? :market_vehicle_auths, [:transporter_id], name: "index_market_vehicle_auths_on_transporter_id"

  end

  def down
    remove_index(:market_vehicle_auths, :request_id) if index_exists?(:market_vehicle_auths, :request_id)
    remove_index(:market_vehicle_auths, :response_id) if index_exists?(:market_vehicle_auths, :response_id)
    remove_index(:market_vehicle_auths, :transporter_id) if index_exists?(:market_vehicle_auths, :transporter_id)

  end
end
