class OfflineEventableWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(event_id)
      event = Event.find_by(id: event_id)
      if event.present?
        event.offline_eventable_updates
      else
        Rails.logger.error "OfflineEventableUpdatesWorker: Record not found for ID: #{record_id}"
      end
    rescue StandardError => e
      Rails.logger.error "OfflineEventableUpdatesWorker: Error occurred - #{e.message}"
    end
end