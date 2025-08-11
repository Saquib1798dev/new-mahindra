class ConstructEmailAndSendWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(pod_zip_async_request_id, user_id, params, user_code, document_url)
    request = PodZipAsyncRequest.find_by(id: pod_zip_async_request_id)
    user = User.find_by(id: user_id)
    return unless request && user

    request.construct_email_and_send(user, params, user_code, document_url)
  end
end
