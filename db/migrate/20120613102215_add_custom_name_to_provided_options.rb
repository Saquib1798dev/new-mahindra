class AddCustomNameToProvidedOptions < ActiveRecord::Migration
  def self.up
    add_column     :provided_service_options, :custom_name, :string
  end

  def self.down
    remove_column  :provided_service_options, :custom_name
  end
end
