class CreateCtTrackingRules < ActiveRecord::Migration
  def change
    create_table :ct_tracking_rules do |t|
      t.integer :company_id
      t.string :object_type, limit: 20
      t.integer :customer_id
      t.integer :transporter_id
      t.integer :origin_city_id
      t.integer :destination_city_id
      t.integer :service_option_id
      t.integer :min_transit_days
      t.integer :rule_priority
      t.integer :task_type_id
      t.string :frequency_uom, limit: 8
      t.integer :frequency_units

      t.timestamps
    end
  end
end
