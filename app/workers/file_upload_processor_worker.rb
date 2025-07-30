# class FileUploadProcessorWorker
#   include Sidekiq::Worker
#   sidekiq_options queue: :file, retry: 2, backtrace: true

#   LOCK_TTL = 2.hour.to_i

#   def perform(file_upload_id, live_run = true, current_user_id = nil, service_provider_id = nil)
#     got_lock = acquire_lock(file_upload_id)
#     unless got_lock
#       Sidekiq.logger.info "Duplicate job skipped for FileUpload #{file_upload_id}"
#       return
#     end

#     begin
#       file_upload = FileUpload.find_by(id: file_upload_id)
#       return unless file_upload
#       return if file_upload.completed?

#       current_user = User.find_by(id: current_user_id)
#       return unless current_user

#       file_upload.process_uploaded_file(live_run, current_user, service_provider_id, file_upload)
#     ensure
#       release_lock(file_upload_id)
#     end
#   end

#   private

#   def redis(&block); Sidekiq.redis(&block); end
#   def lock_key(id); "#{self.class.name}:lock:#{id}"; end

#   def acquire_lock(id)
#     redis { |c| c.set(lock_key(id), 1, nx: true, ex: LOCK_TTL) == 'OK' }
#   end

#   def release_lock(id)
#     redis { |c| c.del(lock_key(id)) }
#   rescue => e
#     Sidekiq.logger.warn("Unlock failed for FileUpload #{id}: #{e.message}")
#   end
# end




# app/workers/file_upload_processor_worker.rb
class FileUploadProcessorWorker
  include Sidekiq::Worker
  sidekiq_options queue: :file, retry: 2, backtrace: true   # adjust as you like

  def perform(file_upload_id,
              live_run          = true,
              current_user_id   = nil,
              service_provider_id = nil)

    file_upload = FileUpload.find_by(id: file_upload_id)
    return unless file_upload                              # file was deleted
    return if file_upload.completed?                       # already processed

    current_user = User.find_by(id: current_user_id)
    return unless current_user                             # user missing

    file_upload.process_uploaded_file(
      live_run,
      current_user,
      service_provider_id,
      file_upload
    )
  end
end
