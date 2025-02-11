class ChangeHandlerColumnTypeInDelayedJobs < ActiveRecord::Migration[5.0]
  def change
    change_column :delayed_jobs, :handler, :longtext
  end
end
