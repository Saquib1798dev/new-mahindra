class CreateLaneServices < ActiveRecord::Migration
  def self.up
    create_table :lane_services do |t|
      t.integer :lane_id, :provided_service_option_id
      t.date :from_date, :to_date
      t.float :min_charges
      t.float :fixed_charges_per_wt_unit
      t.float :forward_transportation_charges_per_wt_unit # Pro-ratable
      t.float :reverse_transportation_charges_per_wt_unit # Pro-ratable
      t.string :wt_unit
      t.text :rating_rule_logic #Currently defaulted and not changeable
      t.timestamps
    end
  end

  def self.down
    drop_table :lane_services
  end
end
