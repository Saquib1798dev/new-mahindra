# # app/workers/manifest_lr_worker.rb
# class ManifestLrWorker
#   include Sidekiq::Worker
#   sidekiq_options queue: :default

#   # Note: keep arguments JSON-safe
#   def perform(manifest_id, params_hash, user_id)
#     # Rehydrate objects
#     m1_instance = ManifestsController.new
#     manifest    = Manifest.find_by(id: manifest_id)
#     user        = User.find_by(id: user_id)

#     unless manifest && user
#       Rails.logger.warn(
#         "ManifestLrWorker: missing records (manifest: #{manifest_id}, user: #{user_id})"
#       )
#       return
#     end
#     safe_params = params_hash.deep_symbolize_keys
#     # Call the original method
#     m1_instance.manifest_lr(manifest_id, params_hash, user)
#   end
# end

# new code for the batches.
class ManifestLrWorker
  include Sidekiq::Worker

  # Now manifest_ids can be an array
  def perform(manifest_ids, params_hash, user_id)
    user = User.find_by(id: user_id)
    return unless user

    safe_params = params_hash.deep_symbolize_keys

    manifest_ids.each do |manifest_id|
      manifest = Manifest.find_by(id: manifest_id)
      next unless manifest

      # Call the controller method
      m1_instance = ManifestsController.new
      # Make sure method is public
      m1_instance.singleton_class.class_eval { public :manifest_lr }

      m1_instance.manifest_lr(manifest_id, safe_params, user)
    end
  end
end
