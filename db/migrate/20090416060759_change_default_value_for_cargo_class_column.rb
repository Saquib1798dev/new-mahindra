class ChangeDefaultValueForCargoClassColumn < ActiveRecord::Migration
  def self.up
    change_column :airline_rate_publications, :cargo_class, :string, :limit => 16, :default => "default"
  end

  def self.down
    change_column :airline_rate_publications, :cargo_class, :string, :default => "CARGO_CLASS_DEFAULT"
  end
end
