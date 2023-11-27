class AddProvidedServiceOptionToLr < ActiveRecord::Migration
  def self.up
    add_column :lrs, :provided_service_option_id, :integer
  end

  def self.down
    remove_column :lrs, :provided_service_option_id
  end
end
