class CreateMarketVehicleAuths < ActiveRecord::Migration
  def up
    create_table :market_vehicle_auths do |t|
      t.integer  :request_id
      t.integer  :response_id
      t.integer  :transporter_id
      t.string   :status

      t.string   :fleet_owner
      t.decimal  :freight_charge, :precision => 12, :scale => 3
      t.text     :reason_for_hire

      t.string   :no_of_packages
      t.decimal  :weight , :precision => 12, :scale => 3
      t.string   :weight_measure
      t.decimal  :volume , :precision => 12, :scale => 3
      t.string   :volume_measure
      
      t.text     :approved_notes
      t.string   :approved_by

      t.text     :rejected_notes
      t.string   :rejected_by

      t.datetime :canceled_date
      t.userstamps
      t.timestamps
    end
  end

   def down
    if table_exists?(:market_vehicle_auths)
      drop_table :market_vehicle_auths
    end
  end
end
