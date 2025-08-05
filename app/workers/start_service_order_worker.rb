# app/workers/start_service_order_worker.rb
class StartServiceOrderWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(order_id, created_through, completion_date)
    order = SupplementaryServiceOrder.find_by(id: order_id)
    return unless order

    order.start_service_order!(created_through, completion_date)
  end
end
