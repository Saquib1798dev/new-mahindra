class MarkAvoAsCompletedWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id, avo_id, percentage_challans)
    challan = Challan.find_by(id: challan_id)
    avo = MarkAvoAsCompletedWorker.find_by(id: avo_id)
    return unless challan && avo

    challan.mark_avo_as_completed(avo, percentage_challans)
  end
end
