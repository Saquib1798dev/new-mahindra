class CreateCities < ActiveRecord::Migration
  def self.up
    create_table :cities do |t|
      t.string :name
      t.string :state
      t.integer :country_id
    end
  end

  def self.down
    drop_table :cities
  end
end
