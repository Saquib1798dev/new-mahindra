class CreateTableEtaComputationJobs < ActiveRecord::Migration
  def up
    unless table_exists?(:eta_computation_jobs)
      create_table :eta_computation_jobs do |t|
        t.column :event_id, :integer
        t.column :status, :string
        t.column :eta_computable_obj_id, :integer
        t.column :eta_computable_obj_type, :string
        t.column :event_time, :datetime
        t.column :lat, :decimal, precision: 10, scale: 8
        t.column :lng, :decimal, precision: 10, scale: 8
        t.timestamps
      end
    end
  end

  def down
    drop_table :eta_computation_jobs if table_exists?(:eta_computation_jobs)
  end
end
