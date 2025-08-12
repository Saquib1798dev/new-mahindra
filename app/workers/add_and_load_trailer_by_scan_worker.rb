class AddAndLoadTrailerByScanWorker
  include Sidekiq::Worker
  sidekiq_options queue: 'default'
  
  def perform(manifest_class, manifest_id, lr_id, package_label, user_id, lat, lng, scan_mode = nil, source = 'Mobile2App')
    manifest = manifest_class.constantize.find_by(id: manifest_id)
    lr = Lr.find_by(id: lr_id)
    user = User.find_by(id: user_id)

    return unless manifest && lr && user

    manifest.add_and_load_trailer_by_scan(lr, package_label, user, lat, lng, scan_mode, source)
  end
end
