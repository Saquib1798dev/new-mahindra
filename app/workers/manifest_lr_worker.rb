# app/workers/manifest_lr_worker.rb
class ManifestLrWorker
  include Sidekiq::Worker
  sidekiq_options queue: :default   # change to :mailers or :docs if you have those

  # Note: keep arguments JSON-safe
  def perform(manifest_id, params_hash, user_id)
    # Rehydrate objects
    m1_instance = ManifestsController.new
    manifest    = Manifest.find_by(id: manifest_id)
    user        = User.find_by(id: user_id)

    unless manifest && user
      Rails.logger.warn(
        "ManifestLrWorker: missing records (manifest: #{manifest_id}, user: #{user_id})"
      )
      return
    end
    safe_params = params_hash.deep_symbolize_keys
    # Call the original method
    m1_instance.manifest_lr(manifest_id, params_hash, user)
  end
end
