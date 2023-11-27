class AddCreatorCompanyIdToContracts < ActiveRecord::Migration
  def self.up
    add_column :contracts, :creator_company_id, :integer
  end

  def self.down
    remove_column :contracts, :creator_company_id
  end
end
