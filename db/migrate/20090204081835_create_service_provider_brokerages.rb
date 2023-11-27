class CreateServiceProviderBrokerages < ActiveRecord::Migration
  def self.up
    create_table :service_provider_brokerages do |t|
      t.integer :service_provider_id
      t.string :service_type
      t.float :fixed_charge
      t.float :percentage_charge
      t.integer :credit_days

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_brokerages
  end
end
