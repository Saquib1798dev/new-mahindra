class OfflineEventableWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(record_id)
      record = Event.find_by(id: record_id)
      if record.present?
        record.offline_eventable_updates
      else
        Rails.logger.error "OfflineEventableUpdatesWorker: Record not found for ID: #{record_id}"
      end
    rescue StandardError => e
      Rails.logger.error "OfflineEventableUpdatesWorker: Error occurred - #{e.message}"
    end
end