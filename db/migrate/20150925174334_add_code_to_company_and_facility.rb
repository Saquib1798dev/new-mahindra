class AddCodeToCompanyAndFacility < ActiveRecord::Migration
  def change
    add_column :companies,  :code, :string, limit: 16
    add_column :facilities, :code, :string, limit: 16
  end
end
