class CreateServiceProviderPromotions < ActiveRecord::Migration
  def self.up
    create_table :service_provider_promotions do |t|
      t.integer :service_provider_id
      t.datetime :validity_starts_at
      t.datetime :validity_ends_at
      t.string :origin_city
      t.string :destination_city
      t.string :mode
      t.float :rate_per_kg_km

      t.userstamps
      t.timestamps
    end
  end

  def self.down
    drop_table :service_provider_promotions
  end
end
