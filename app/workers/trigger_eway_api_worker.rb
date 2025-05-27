class TriggerEwayApiWorker
  include Sidekiq::Worker

  def perform(eway_api_id)
    eway_api = EwayApi.find_by(id: eway_api_id)
    return unless eway_api

    eway_api.trigger_eway_api
  end
end
