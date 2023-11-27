class AddIndexToSupplementaryServiceOrderCompanyIdAndNumber < ActiveRecord::Migration
  def up
    add_index :supplementary_service_orders, [:company_id, :number]
  end

  def down
    remove_index :supplementary_service_orders, [:company_id, :number]
  end
end
