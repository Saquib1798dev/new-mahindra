class ServiceOrderRelated < ActiveRecord::Migration
  def up
    CategoryCodeType.create(category:"SupplementaryService", managed_by_shipx_customer: true )
    add_column :service_items, :provided_service_id, :integer unless column_exists?(:service_items, :provided_service_id)
  end

  def down
    remove_column :service_items, :provided_service_id if column_exists?(:service_items, :provided_service_id)
    CategoryCodeType.where(category:"SupplementaryService").map(&:destroy)
  end
end
