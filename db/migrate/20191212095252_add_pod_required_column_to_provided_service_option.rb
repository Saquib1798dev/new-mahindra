class AddPodRequiredColumnToProvidedServiceOption < ActiveRecord::Migration
  def self.up
   add_column :provided_service_options, :physical_pod_required, :boolean, :default => false
  end

  def self.down
   remove_column :provided_service_options, :physical_pod_required 
  end
end
