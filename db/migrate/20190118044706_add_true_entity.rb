class AddTrueEntity < ActiveRecord::Migration
  def up
    add_column :analytics_jobs, :true_entity_type, :string, limit: 50, default: nil unless column_exists?(:analytics_jobs, :true_entity_type) 
    add_column :analytics_jobs, :batch_id, :string, limit:40, default: nil unless column_exists?(:analytics_jobs, :batch_id) 
    add_index  :analytics_jobs, [:true_entity_type, :entity_id] unless index_exists?(:analytics_jobs, [:true_entity_type, :entity_id])
    add_index  :analytics_jobs, :batch_id unless index_exists?(:analytics_jobs, :batch_id)
  end

  def down
    remove_index  :analytics_jobs, :batch_id if index_exists?(:analytics_jobs, :batch_id)
    remove_index  :analytics_jobs, [:true_entity_type, :entity_id]   if index_exists?(:analytics_jobs, [:true_entity_type, :entity_id])
    remove_column :analytics_jobs, :true_entity_type if column_exists?(:analytics_jobs, :true_entity_type)
    remove_column :analytics_jobs, :batch_id if column_exists?(:analytics_jobs, :batch_id)
  end

end
