class CreateServiceOptions < ActiveRecord::Migration
  def self.up
    create_table :service_options do |t|
      t.integer :service_id
      t.string  :name
      t.timestamps
    end
  end

  def self.down
    drop_table :service_options
  end
end
