# app/workers/synchronous_initialize_responses_worker.rb
class SynchronousInitializeResponsesWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(request_id)
    request = Request.find_by(id: request_id)
    return unless request

    request.synchronous_initialize_responses
  end
end
