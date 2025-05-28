class SidekiqWorker < ActiveRecord::Base
  validates_uniqueness_of     :worker_name
  
  def self.is_worker_active?(worker_name)

      worker = SidekiqWorker.where(worker_name: worker_name&.to_s).last
      worker.present? && worker.is_active
  end
end