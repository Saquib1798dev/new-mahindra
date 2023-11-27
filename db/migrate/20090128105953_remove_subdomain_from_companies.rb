class RemoveSubdomainFromCompanies < ActiveRecord::Migration
  def self.up
    remove_column :companies, :subdomain
  end

  def self.down
    add_column :companies, :subdomain, :string
  end
end
