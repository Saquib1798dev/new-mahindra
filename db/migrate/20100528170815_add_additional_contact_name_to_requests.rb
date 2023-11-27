class AddAdditionalContactNameToRequests < ActiveRecord::Migration
  def self.up
    add_column :requests, :additional_contact_name, :string, :limit => 30
  end

  def self.down
    remove_column :requests, :additional_contact_name
  end
end
