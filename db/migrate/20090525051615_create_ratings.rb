class CreateRatings < ActiveRecord::Migration
  def self.up
    create_table :ratings do |t|
      t.integer :service_provider_id
      t.string  :origin
      t.string  :destination
      t.integer :star
      t.boolean :supports_online_tracking, :default => true
      t.boolean :supports_pickup, :default => true
      t.boolean :supports_delivery, :default => true
      t.integer :free_insurance_limit

      t.timestamps
    end
  end

  def self.down
    drop_table :ratings
  end
end
