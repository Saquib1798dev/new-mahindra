# app/workers/async_request_worker.rb
class AsyncRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(async_request_id, user_id)
    async_request = AsyncRequest.find(async_request_id)
    user = User.find(user_id)

    async_request.process_request(user)
  end
end
#       end
