# class AggressiveGCMiddleware
#   def call(worker, job, queue)
#     yield
#   ensure
#     GC.start(full_mark: true, immediate_sweep: true)
#   end
# end

# Sidekiq.configure_server do |config|
#   config.server_middleware do |chain|
#     chain.add AggressiveGCMiddleware
#   end
# end
