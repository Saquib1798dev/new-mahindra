class ConstructEmailAndSendWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'

  def perform(pod_zip_async_request_id, user_id, params, user_code, document_url, pod_zip_async_request_class_name)
    begin
      request = pod_zip_async_request_class_name.constantize.find(pod_zip_async_request_id)
      user = User.find(user_id)
      params = params.with_indifferent_access
      request.construct_email_and_send(user, params, user_code, document_url)
    rescue StandardError => e
      Rails.logger.error("Error in ConstructEmailAndSendWorker: #{e.message}")
    end
  end
end
