class OfflineEventableWorker
    include Sidekiq::Worker
    sidekiq_options queue: 'offline'
  
    def perform(event_id)
      event = Event.find(event_id)
      event.offline_eventable_updates
    rescue ActiveRecord::RecordNotFound => e
      Rails.logger.error "OfflineEventableWorker: Event not found id=#{event_id} (#{e.class}: #{e.message})"
      raise
    end
end