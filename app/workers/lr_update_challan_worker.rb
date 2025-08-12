class LrUpdateChallanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(lr_id, challan_id)
    lr = Lr.find_by(id: lr_id)
    challan = Challan.find_by(id: challan_id)
    return unless lr && challan

    lr.update_challan(challan)
  end
end
