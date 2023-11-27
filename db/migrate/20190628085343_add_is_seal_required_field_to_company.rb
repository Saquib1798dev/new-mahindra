class AddIsSealRequiredFieldToCompany < ActiveRecord::Migration
  def self.up
    add_column :companies, :is_seal_required, :boolean, default: false
  end

  def self.down
    remove_column :companies, :is_seal_required
  end
end
