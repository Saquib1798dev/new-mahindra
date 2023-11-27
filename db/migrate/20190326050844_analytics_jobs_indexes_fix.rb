class AnalyticsJobsIndexesFix < ActiveRecord::Migration
  def up
    remove_index :analytics_jobs, name: 'idx_analytics_jobs_on_shipx_cust_id_entity_type_status' if index_exists?(:analytics_jobs,  [:shipx_cust_id, :entity_type, :status], name: 'idx_analytics_jobs_on_shipx_cust_id_entity_type_status')
    remove_index :analytics_jobs, [:true_entity_type, :entity_id] if index_exists?(:analytics_jobs, [:true_entity_type, :entity_id])
    add_index :analytics_jobs, [:shipx_cust_id, :true_entity_type, :status, :entity_id], name: 'idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id' unless index_exists?(:analytics_jobs, [:shipx_cust_id, :true_entity_type, :status, :entity_id], name: 'idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id')
  end

  def down
    remove_index :analytics_jobs, name: 'idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id' if index_exists?(:analytics_jobs,  [:shipx_cust_id, :true_entity_type, :status, :entity_id], name: 'idx_anlaytics_jobs_cust_id_t_entity_type_status_entity_id')
    add_index :analytics_jobs, [:shipx_cust_id, :entity_type, :status], name: 'idx_analytics_jobs_on_shipx_cust_id_entity_type_status' unless index_exists?(:analytics_jobs,  [:shipx_cust_id, :entity_type, :status], name: 'idx_analytics_jobs_on_shipx_cust_id_entity_type_status')
    add_index :analytics_jobs, [:true_entity_type, :entity_id] unless index_exists?(:analytics_jobs, [:true_entity_type, :entity_id])
  end
end
