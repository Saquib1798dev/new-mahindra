class TriggerEwayApiWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eway_api_id)
    eway_api = EwayApi.find(eway_api_id)
    eway_api.trigger_eway_api
  rescue  ActiveRecord::RecordNotFound => e
    Rails.logger.error "TriggerEwayApiWorker: Not found ID=#{eway_api_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)    
  end
end
