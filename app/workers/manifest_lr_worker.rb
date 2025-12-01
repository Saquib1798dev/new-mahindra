# new code for the batches.
class ManifestLrWorker
  include Sidekiq::Worker

  # Now manifest_ids can be an array
  def perform(manifest_ids, params_hash, user_id)
  begin
    params_hash = params_hash.with_indifferent_access
    Array(manifest_ids).each do |id|
      m1_instance = ManifestsController.new
      manifest    = Manifest.find(id)
      user        = User.find(user_id)
      next unless manifest && user
      #m1_instance.manifest_lr(id, params_hash, user)
      m1_instance.send(:manifest_lr, id, params_hash, user)
    end
  rescue => e
    Rails.logger.error "ManifestLrWorker: manifest_ids=#{manifest_ids} user_id=#{user_id} #{e.class}: #{e.message}"
    raise 
  end
end
