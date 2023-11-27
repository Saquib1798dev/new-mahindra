class CreateProvidedServiceOptions < ActiveRecord::Migration
  def self.up
    create_table :provided_service_options do |t|
      t.integer :provided_service_id
      t.integer :service_option_id
      t.timestamps
    end
  end

  def self.down
    drop_table :provided_service_options
  end
end
