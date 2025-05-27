class RecomputeWorker
    include Sidekiq::Worker
    
    def perform(manifest_id)
      manifest = Manifest.find(manifest_id)
  
      # Use send to call the private method
      manifest.send(:recompute_estimated_and_current_time_from_manifest_date)
    end
  end
  