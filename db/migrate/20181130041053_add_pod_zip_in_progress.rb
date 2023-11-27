class AddPodZipInProgress < ActiveRecord::Migration
  def up
    add_column :invoices, :pod_zip_in_progress, :boolean, default: false unless column_exists?(:invoices, :pod_zip_in_progress)
  end

  def down
    remove_column :invoices, :pod_zip_in_progress if column_exists?(:invoices, :pod_zip_in_progress)
  end
end
