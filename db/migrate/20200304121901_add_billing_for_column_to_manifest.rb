class AddBillingForColumnToManifest < ActiveRecord::Migration
  def up
  	add_column :manifests, :billing_for, :string unless column_exists?(:manifests, :billing_for)
  end

  def down
  	remove_column :manifests, :billing_for if column_exists?(:manifests, :billing_for)
  end
end
