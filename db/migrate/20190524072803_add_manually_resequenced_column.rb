class AddManuallyResequencedColumn < ActiveRecord::Migration
  def up
    add_column :manifests, :manually_resequenced, :boolean, default: false unless column_exists?(:manifests, :manually_resequenced)
  end

  def down
    remove_column :manifests, :manually_resequenced if column_exists?(:manifests, :manually_resequenced)
  end
end
