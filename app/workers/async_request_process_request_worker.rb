class AsyncRequestProcessRequestWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'addnl'

  def perform(async_request_id, user_id)
    async_request = AsyncRequest.find_by(id: async_request_id)
    user = User.find_by(id: user_id)
    return unless async_request && user

    async_request.process_request(user)
  end
end
