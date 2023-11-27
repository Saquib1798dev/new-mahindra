class RestructureFacilities < ActiveRecord::Migration
  def self.up
    remove_column :facilities, :country
    add_column :facilities, :country_id, :integer
  end

  def self.down
  end
end
