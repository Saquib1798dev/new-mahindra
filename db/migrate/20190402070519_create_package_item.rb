class CreatePackageItem < ActiveRecord::Migration
  def self.up
    create_table :package_items do |t|
      t.integer    :lr_id
      t.integer    :lr_content_id
      t.integer    :product_id
      t.string     :label
      t.integer    :shipper_id
      t.integer    :service_provider_id
      t.integer    :provider_id
      t.boolean    :is_system_recorded, default: false
      t.userstamps
      t.timestamps
    end
    add_index(:package_items, [:lr_id, :lr_content_id]) unless index_exists?(:package_items, [:lr_id, :lr_content_id])
    add_index(:package_items, [:label]) unless index_exists?(:package_items, [:label])
  end

  def self.down
    remove_index(:package_items, [:lr_id, :lr_content_id]) if index_exists?(:package_items, [:lr_id, :lr_content_id])
    remove_index(:package_items, [:label]) if index_exists?(:package_items, [:label])
    drop_table :package_items
  end
end
