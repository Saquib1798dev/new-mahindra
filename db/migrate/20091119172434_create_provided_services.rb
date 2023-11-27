class CreateProvidedServices < ActiveRecord::Migration
  def self.up
    create_table :provided_services do |t|
      t.integer :service_provider_id
      t.integer :service_id
      t.float   :min_weight 
      t.float   :max_weight
      t.timestamps
    end
  end

  def self.down
    drop_table :provided_services
  end
end
