# new code for the batches.
class ManifestLrWorker
  include Sidekiq::Worker

  # Now manifest_ids can be an array
   def perform(manifest_ids, params_hash, user_id)
    Array(manifest_ids).each do |id|
      m1_instance = ManifestsController.new
      manifest    = Manifest.find_by(id: id)
      user        = User.find_by(id: user_id)
      next unless manifest && user

      #m1_instance.manifest_lr(id, params_hash, user)
      m1_instance.send(:manifest_lr, id, params_hash, user)
    end
  end

end
