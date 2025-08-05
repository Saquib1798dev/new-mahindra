class ReallocateCostAndRevenueContributerWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(transport_order_id)
    transport_order = TransportOrder.find_by(id: transport_order_id)
    return unless transport_order

    transport_order.reallocate_cost_and_revenue_contributer
  end
end
