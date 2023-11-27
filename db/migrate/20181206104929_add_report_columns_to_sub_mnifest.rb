class AddReportColumnsToSubMnifest < ActiveRecord::Migration
  def up
    add_column :sub_manifests, :entry_planned_stop_id, :integer, default: nil unless column_exists?(:sub_manifests, :entry_planned_stop_id)
    add_column :sub_manifests, :exit_planned_stop_id, :integer, default: nil unless column_exists?(:sub_manifests, :exit_planned_stop_id)
    add_column :sub_manifests, :loaded_wt, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :loaded_wt)
    add_column :sub_manifests, :unloaded_wt, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :unloaded_wt)
    add_column :sub_manifests, :loaded_vol, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :loaded_vol)
    add_column :sub_manifests, :unloaded_vol, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :unloaded_vol)
    add_column :sub_manifests, :loaded_ch_wt, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :loaded_ch_wt)
    add_column :sub_manifests, :unloaded_ch_wt, :decimal, :precision =>12, :scale => 3, default: nil unless column_exists?(:sub_manifests, :unloaded_ch_wt)
  end

  def down
    remove_column :sub_manifests, :entry_planned_stop_id if column_exists?(:sub_manifests, :entry_planned_stop_id)
    remove_column :sub_manifests, :exit_planned_stop_id if column_exists?(:sub_manifests, :exit_planned_stop_id)
    remove_column :sub_manifests, :loaded_wt if column_exists?(:sub_manifests, :loaded_wt)
    remove_column :sub_manifests, :unloaded_wt if column_exists?(:sub_manifests, :unloaded_wt)
    remove_column :sub_manifests, :loaded_vol if column_exists?(:sub_manifests, :loaded_vol)
    remove_column :sub_manifests, :unloaded_vol if column_exists?(:sub_manifests, :unloaded_vol)
    remove_column :sub_manifests, :loaded_ch_wt if column_exists?(:sub_manifests, :loaded_ch_wt)
    remove_column :sub_manifests, :unloaded_ch_wt if column_exists?(:sub_manifests, :unloaded_ch_wt)
  end
end
