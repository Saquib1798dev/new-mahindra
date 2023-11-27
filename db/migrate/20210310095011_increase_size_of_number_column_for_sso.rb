class IncreaseSizeOfNumberColumnForSso < ActiveRecord::Migration
 def up
  	change_column :supplementary_service_orders, :number, :string, :limit => 50
  end

  def down
  	change_column :supplementary_service_orders, :number, :string, :limit => 20
  end
end
