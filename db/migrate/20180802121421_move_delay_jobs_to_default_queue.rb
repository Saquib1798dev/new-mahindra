class MoveDelayJobsToDefaultQueue < ActiveRecord::Migration
  def change
    Delayed::Job.where(queue: nil, failed_at: nil).update_all(queue: 'default')
  end
end
