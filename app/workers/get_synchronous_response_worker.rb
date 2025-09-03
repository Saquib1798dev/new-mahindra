# app/workers/get_synchronous_response_worker.rb
require "ostruct"

class GetSynchronousResponseWorker
  include Sidekiq::Worker
  sidekiq_options queue: "default"

  # NOTE: 2 args now: (id, payload)
  def perform(eway_api_id, payload)
    # tolerate a JSON string just in case
    payload = JSON.parse(payload) rescue payload if payload.is_a?(String)
    response_wrapper = OpenStruct.new(response: payload)
    eway_api = EwayApi.find(eway_api_id)
    eway_api.get_synchronous_response(response_wrapper)
  rescue ActiveRecord::RecordNotFound => e 
    Rails.logger.error "GetSynchronousResponseWorker: Not found ID=#{eway_api_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)    
  rescue StandardError => e
    Rails.logger.error "GetSynchronousResponseWorker: Error processing ID=#{eway_api_id} (#{e.class}: #{e.message})"
    raise  # re-raise so Sidekiq marks as failed (no silent swallow)
  end
end
