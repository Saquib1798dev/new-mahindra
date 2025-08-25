# class TriggerAnalyticsJobsWorker
#     include Sidekiq::Worker
#     #sidekiq_options queue: 'default'
  
#     def perform(transport_order_id)
#         # Find the transport order by ID
#         transport_order = TransportOrder.find_by(id: transport_order_id)
    
#         if transport_order
#           # Call the method on the transport_order object
#           transport_order.trigger_analytics_jobs_for_related_models_for_to
#         else
#           Rails.logger.error "TriggerAnalyticsJobsForTransportOrderWorker: TransportOrder with ID #{transport_order_id} not found."
#         end
#       end
# end

class TriggerAnalyticsLrWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
 
  def perform(lr_id)
    Rails.logger.info "inside TriggerAnalyticsLrWorker #{lr_id}"
    lr = Lr.find_by(id: lr_id)
    if lr
      Rails.logger.info "TriggerAnalyticsLrWorker: Found lr with ID: #{lr&.id}"
      lr.trigger_analytics_jobs_for_related_models_for_lr
    else
      Rails.logger.error "TriggerAnalyticsLrWorker: Failed to find lr with ID: #{lr_id}"
    end
  rescue StandardError => e
    Rails.logger.error "TriggerAnalyticsLrWorker: Error occurred - #{e.message}"
  end
end