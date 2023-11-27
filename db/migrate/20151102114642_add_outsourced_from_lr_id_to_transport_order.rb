class AddOutsourcedFromLrIdToTransportOrder < ActiveRecord::Migration
  def change
    add_column  :transport_orders, :outsourced_from_lr_id, :integer
  end
end
