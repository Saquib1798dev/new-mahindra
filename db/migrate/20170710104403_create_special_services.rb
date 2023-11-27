class CreateSpecialServices < ActiveRecord::Migration
  def self.up
    create_table :special_services do |t|
      t.string   :name
      t.integer  :service_id
      t.string   :charge_type
      t.userstamps
      t.timestamps
    end
    create_table :special_service_lines do |t|
      t.integer   :special_service_id
      t.integer   :requestable_id
      t.string    :requestable_type
      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :special_services
  	drop_table :special_service_lines
  end
end
