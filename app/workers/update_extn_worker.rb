class UpdateExtnWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(to_id,refresh)
    transport_order = TransportOrder.find(to_id)
    transport_order.update_extn_attr(refresh)
  rescue ActiveRecord::RecordNotFound => e                
    Rails.logger.error "UpdateExtnWorker: Not found ID=#{to_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end 
end