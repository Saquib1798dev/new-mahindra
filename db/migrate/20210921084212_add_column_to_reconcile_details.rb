class AddColumnToReconcileDetails < ActiveRecord::Migration
  def up
    unless column_exists?(:reconcile_details, :search_count)
      add_column :reconcile_details, :reference_number, :string
    end
  end

  def down
    if column_exists?(:reconcile_details, :search_count)
      remove_column :reconcile_details, :reference_number
    end
  end
end
