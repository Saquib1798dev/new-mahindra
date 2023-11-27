class AddColumnAutoRecomputeEtaOnCompany < ActiveRecord::Migration
  def up
    add_column :companies, :auto_recompute_eta, :boolean, default: false unless column_exists?(:companies, :auto_recompute_eta)
  end

  def down
    remove_column :companies, :auto_recompute_eta if column_exists?(:companies, :auto_recompute_eta)
  end
end
