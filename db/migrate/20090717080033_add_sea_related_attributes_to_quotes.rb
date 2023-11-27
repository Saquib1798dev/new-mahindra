class AddSeaRelatedAttributesToQuotes < ActiveRecord::Migration
  def self.up
    add_column :quotes, :ready_for_sea_shipping_in, :string
    rename_column :quotes, :is_ftl, :is_full_load
    rename_column :quotes, :truck_type, :truck_or_container_type
    rename_column :quotes, :truck_category, :truck_or_container_category
    rename_column :quotes, :number_of_trucks_required, :number_of_trucks_or_containers_required
  end

  def self.down
    remove_column :quotes, :ready_for_sea_shipping_in
  end
end
