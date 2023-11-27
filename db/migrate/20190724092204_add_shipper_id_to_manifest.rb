class AddShipperIdToManifest < ActiveRecord::Migration
  def up
		unless column_exists?(:manifests, :shipper_id)
			add_column :manifests, :shipper_id, :integer
		end
	end

	def down
		if column_exists?(:manifests, :shipper_id)
			remove_column :manifests, :shipper_id
		end
	end
end
