class  AddProvidedServiceOptionToResponse < ActiveRecord::Migration
  def self.up
    add_column :responses, :provided_service_option_id, :integer
  end

  def self.down
    remove_column :responses, :provided_service_option_id
  end
end
