class RemoveStatusColsFromEwayApi < ActiveRecord::Migration
  def up
    remove_column :eway_apis, :lr_status if column_exists?(:eway_apis, :lr_status)
    remove_column :eway_apis, :status if column_exists?(:eway_apis, :status)
  end

  def down
    add_column :eway_apis, :status, :string unless column_exists?(:eway_apis, :status)
    add_column :eway_apis, :lr_status, :string unless column_exists?(:eway_apis, :lr_status)
  end
end
