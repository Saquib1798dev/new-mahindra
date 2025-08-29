# app/workers/update_last_event_at_worker.rb
class UpdateLastEventAtWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'default'
  
    def perform(lr_id)
      # Find the Lr record by ID
      begin
        lr = Lr.find(lr_id)
      rescue ActiveRecord::RecordNotFound => e
        Rails.logger.error "UpdateLastEventAtWorker: Lr not found with ID=#{lr_id} (#{e.class}: #{e.message})"
        raise 
      end
      # Call the method on the lr object
      lr.update_last_event_at!
    end
  end
  