# app/workers/manage_sell_based_buy_side_provision_with_cost_worker.rb
class ManageSellBasedBuySideProvisionWithCostWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'provision'

  def perform(lr_id, cost_id)
    lr = Lr.find_by(id: lr_id)
    cost = TransportOrder.find_by(id: cost_id) if cost_id.present?

    return unless lr

    SapProvision.new.manage_sell_based_buy_side_provision_for(lr, cost)
  end
end
