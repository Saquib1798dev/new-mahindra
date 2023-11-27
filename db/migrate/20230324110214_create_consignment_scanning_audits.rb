class CreateConsignmentScanningAudits < ActiveRecord::Migration
  def self.up
    create_table :consignment_scanning_audits do |t|
      t.integer :lr_id
      t.integer :manifest_id
      t.integer :original_manifest_id
      t.integer :manifest_stop_id
      t.integer :user_id
      t.integer :scanned_at_facility
      t.datetime :scanned_time
      t.string   :status
      t.userstamps
      t.timestamps
    end

    unless column_exists?(:planned_stops, :is_scan_complete)
      add_column :planned_stops, :is_scan_complete, :boolean
    end
  end

  def self.down
    drop_table :consignment_scanning_audits

    if column_exists?(:planned_stops, :is_scan_complete)
      remove_column :planned_stops, :is_scan_complete
    end
  end
end
