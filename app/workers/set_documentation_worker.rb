class SetDocumentationWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(quote_id)
      quote = Quote.find_by(id: event_id)
      if quote
        quote.set_documentation_attributes
      else
        Rails.logger.error "SetDocumentationWorker: Failed to find Quote with ID: #{quote_id}"
      end
    rescue StandardError => e
      Rails.logger.error "SetDocumentationWorker: Error - #{e.message}"
    end
end