class CreateCostRevenueRequestWorker
    include Sidekiq::Worker
    #sidekiq_options queue: 'default'
  
    def perform(requestable_class, requestable_id)
      requestable = requestable_class.constantize.find_by(id: requestable_id)
      if requestable.present?
        requestable.create_cost_revenue_for_requestable
      else
        Rails.logger.error "CreateCostRevenueForRequestableWorker: Requestable #{requestable_class} with ID #{requestable_id} not found"
      end
    rescue StandardError => e
      Rails.logger.error "CreateCostRevenueForRequestableWorker: Failed to create cost revenue - #{e.message}"
    end
  end