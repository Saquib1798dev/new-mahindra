class ManageSellBasedBuySideProvisionWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'provision'

  def perform(lr_id)
    lr = Lr.find_by(id: lr_id)
    return if lr.blank?

    provision_handler = SapProvision.new
    provision_handler.manage_sell_based_buy_side_provision_for(lr)
  end
end
