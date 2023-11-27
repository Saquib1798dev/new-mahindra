class AddEtaBaseOnToCompany < ActiveRecord::Migration
  def up
	  add_column :companies, :eta_based_on, :string
  end

  def down
	  remove_column :companies, :eta_based_on
  end
end
