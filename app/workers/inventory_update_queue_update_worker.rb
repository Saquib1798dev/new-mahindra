class InventoryUpdateQueueUpdateWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(queue_attributes, validated = false, check_for_snapshot = false)
    inventory_upd_queue = InventoryUpdateQueue.new(queue_attributes)
    InventoryUpdateQueue.update(inventory_upd_queue, validated, check_for_snapshot)
  end
end
