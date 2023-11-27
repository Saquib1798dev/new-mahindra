class AddServiceLaneServiceToProvidedServiceOption < ActiveRecord::Migration
  def change
    add_column :provided_service_options, :transit_provided_service_option_id, :integer
  end
end
