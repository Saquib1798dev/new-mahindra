class MarkAvoAsCompletedWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(challan_id, avo_id, percentage_challans)
    challan = Challan.find(challan_id)
    avo = AttachedVehicleOrder.find(avo_id)
    rescue  ActiveRecord::RecordNotFound => e
      Rails.logger.error "MarkAvoAsCompletedWorker: Not found ID=#{challan_id} or ID=#{avo_id} (#{e.class}: #{e.message})"
      raise  # re-raise so Sidekiq marks as failed (no silent swallow)      
    end 
    challan.mark_avo_as_completed(avo, percentage_challans)
  end
end
