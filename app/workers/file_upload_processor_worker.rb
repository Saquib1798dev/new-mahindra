class FileUploadProcessorWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'file', retry: 2, backtrace: true

  def perform(file_upload_id, live_run, current_user_id, service_provider_id)
    file_upload = FileUpload.find(file_upload_id)
    current_user = User.find(current_user_id)
    file_upload.process_uploaded_file(live_run, current_user, service_provider_id, file_upload)
  end
end