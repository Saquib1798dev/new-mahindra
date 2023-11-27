class AddIndicesOnVariousColumns < ActiveRecord::Migration
  def self.up
    add_index :companies, :id
    add_index :states, :id
    add_index :truck_categories, :id
    add_index :provided_services, :service_provider_id
    add_index :serviced_states, :service_provider_id
    add_index :serviced_states, :state_id
    add_index :serviced_truck_categories, :service_provider_id
    add_index :facilities, :company_id
    add_index :coordinates, [:coordinatable_id, :coordinatable_type]
  end

  def self.down
    remove_index :companies, :id
    remove_index :states, :id
    remove_index :truck_categories, :id
    remove_index :provided_services, :service_provider_id
    remove_index :serviced_states, :service_provider_id
    remove_index :serviced_states, :state_id
    remove_index :serviced_truck_categories, :service_providers_id
    remove_index :facilities, :company_id
    remove_index :coordinates, [:coordinatable_id, :coordinatable_type]
  end
end
