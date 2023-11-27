class RemoveModeOfTransportFromResponse < ActiveRecord::Migration
  def self.up
    remove_column :quote_service_provider_responses, :mode_of_transport
  end

  def self.down
    add_column :quote_service_provider_responses, :mode_of_transport, :string
  end
end
