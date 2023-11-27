class MoveCargoClassToAirlineRatePublicationsTable < ActiveRecord::Migration
  def self.up
    remove_column :airline_rates, :cargo_class
    add_column :airline_rate_publications, :cargo_class, :string, :default => "CARGO_CLASS_DEFAULT"
  end

  def self.down
    add_column :airline_rates, :cargo_class, :string
    remove_column :airline_rate_publications, :cargo_class
  end
end
