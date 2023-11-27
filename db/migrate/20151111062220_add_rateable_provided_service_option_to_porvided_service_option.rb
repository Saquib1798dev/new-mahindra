class AddRateableProvidedServiceOptionToPorvidedServiceOption < ActiveRecord::Migration
  def change
    add_column :provided_service_options, :rateable_provided_service_option_id, :integer
  end
end
