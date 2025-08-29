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
    lr = Lr.find(lr_id)
    lr.trigger_analytics_jobs_for_related_models_for_lr
  rescue ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerAnalyticsJobsWorker: Record not found for ID: #{lr_id}"
    raise                 
  end 
end