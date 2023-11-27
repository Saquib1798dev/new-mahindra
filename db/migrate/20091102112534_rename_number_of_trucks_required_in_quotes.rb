class RenameNumberOfTrucksRequiredInQuotes < ActiveRecord::Migration
  def self.up
    rename_column :quotes, :number_of_trucks_or_containers_required, :number_of_trucks_required
  end

  def self.down
    rename_column :quotes, :number_of_trucks_required, :number_of_trucks_or_containers_required
  end
end
