class GetSynchronousResponseWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(eway_api_id, change_response, response)
    response = OpenStruct.new(response: response) if change_response
    eway_api = EwayApi.find_by(id: eway_api_id)
    return unless eway_api
    eway_api.get_synchronous_response(response)
  end
end
