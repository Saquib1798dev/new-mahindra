# app/workers/update_last_event_at_worker.rb
class UpdateLastEventAtWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'default'
  
    def perform(lr_id)
      # Find the Lr record by ID
      lr = Lr.find(lr_id)
      
      # Call the method on the lr object
      lr.update_last_event_at!
    end
  end
  