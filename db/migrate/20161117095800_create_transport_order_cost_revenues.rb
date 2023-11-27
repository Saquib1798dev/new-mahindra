class CreateTransportOrderCostRevenues < ActiveRecord::Migration
  def self.up
    create_table :transport_order_cost_revenues do |t|
      t.integer   :cost_contributer_id
      t.integer   :cost_service_provider_id
      t.decimal   :cost_percentage
      t.integer   :shipper_id
    	t.integer 	:revenue_contributer_id
      t.integer   :revenue_service_provider_id
      t.decimal   :revenue_percentage
  		t.boolean 	:is_pickup
  		t.boolean 	:is_line_haul
  		t.boolean 	:is_delivery
      t.timestamps
    end
  end

  def self.down
  	drop_table :transport_order_cost_revenues
  end
end
