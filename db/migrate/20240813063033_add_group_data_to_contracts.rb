class AddGroupDataToContracts < ActiveRecord::Migration
  def change
    add_column :contracts, :group_data, :text #:json
  end
end