class AddCostCenterAndProfitCenterAndBusinessAreaToContracts < ActiveRecord::Migration
  def change
    add_column :contracts, :cost_center, :string
    add_column :contracts, :profit_center, :string
    add_column :contracts, :business_area, :string
  end
end
