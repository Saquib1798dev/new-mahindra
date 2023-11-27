class CreateManifestStops < ActiveRecord::Migration
  def self.up
    create_table :manifest_stops do |t|
      t.integer :manifest_id
      t.integer :stop_sequence
      t.string  :stop_type,    :limit => 10
      t.string  :stop_area,    :limit => 50
      t.string  :stop_company, :limit => 50
      t.integer :number_of_consignments
    end
  end

  def self.down
    drop_table :manifest_stops
  end
end
