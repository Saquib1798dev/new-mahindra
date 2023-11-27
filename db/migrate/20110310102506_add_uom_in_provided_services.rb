class AddUomInProvidedServices < ActiveRecord::Migration
  def self.up
    add_column :provided_services, :uom, :string, :limit => 20
    rename_column :provided_services, :max_weight, :max_units
    rename_column :provided_services, :min_weight, :min_units
    all_partial_provided_service_ids = Service.all.select { |s| s.is_partial_load == true }.map(&:provided_services).flatten.map(&:id)
    ProvidedService.update_all({:uom => Request::KGS}, {:id => all_partial_provided_service_ids})
  end

  def self.down
    rename_column :provided_services, :max_units, :max_weight
    rename_column :provided_services, :min_units, :min_weight
    remove_column :provided_services, :uom
  end
end
