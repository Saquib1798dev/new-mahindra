class AddArchiveFlagToTransportOrder < ActiveRecord::Migration
  def change
    add_column :transport_orders, :archive, :boolean ,default: false
  end
end
