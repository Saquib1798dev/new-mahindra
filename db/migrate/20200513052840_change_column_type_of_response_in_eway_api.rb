class ChangeColumnTypeOfResponseInEwayApi < ActiveRecord::Migration
  def up
    change_column :eway_apis, :response, :text
  end

  def down
    change_column :eway_apis, :response, :string
  end
end
