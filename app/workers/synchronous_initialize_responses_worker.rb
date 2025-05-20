# app/workers/synchronous_initialize_responses_worker.rb
class SynchronousInitializeResponsesWorker
  include Sidekiq::Worker

  def perform(request_id)
    request = Request.find_by(id: request_id)
    return unless request

    request.synchronous_initialize_responses
  end
end
