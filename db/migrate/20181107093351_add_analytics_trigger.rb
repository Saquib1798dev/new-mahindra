class AddAnalyticsTrigger < ActiveRecord::Migration
  def up
    unless table_exists?(:analyitcs_jobs)
      create_table :analytics_jobs do |t|
        t.references :entity, polymorphic: true, null: false
        t.integer    :shipx_cust_id, null: false
        t.string     :status, null: false, limit: 1, default: 'o'
        t.userstamps
        t.timestamps
      end
      add_index :analytics_jobs, [:shipx_cust_id, :entity_type, :status], name: 'idx_analytics_jobs_on_shipx_cust_id_entity_type_status'
      add_index :analytics_jobs, [:entity_type, :entity_id], name: 'idx_analytics_jobs_on_entity'
    end
    add_column :companies, :analytics_enabled, :boolean unless column_exists?(:companies, :analytics_enabled)
  end

  def down
    drop_table    :analytics_jobs if table_exists?(:analytics_jobs)
    remove_column :companies, :analytics_enabled if column_exists?(:companies, :analytics_enabled)
  end
end
