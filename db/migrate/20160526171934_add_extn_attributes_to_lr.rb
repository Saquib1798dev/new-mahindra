class AddExtnAttributesToLr < ActiveRecord::Migration
  def change
    add_column :transport_orders, :extn_attrs, :binary, limit: 2.megabytes 
  end
end
