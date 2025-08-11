# app/workers/reinitialize_responses_worker.rb
class ReinitializeResponsesWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(request_id)
    request = Request.find_by(id: request_id)
    return unless request

    request.reinitialize_responses
  end
end
